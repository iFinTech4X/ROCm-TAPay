#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
runtime="${TAPAY_RUNTIME_DIR:-/home/jovyan/tapay-runtime}"
binary="${TAPAY_LLAMA_SERVER:-$runtime/llama.cpp/build/bin/llama-server}"
model="${TAPAY_MODEL_FILE:-$runtime/models/Qwen3-8B-Q4_K_M.gguf}"
: "${TAPAY_LOCAL_MODEL_KEY:=local}"
export TAPAY_LOCAL_MODEL_KEY
python_bin="${TAPAY_PYTHON:-.venv/bin/python}"
[[ -x "$python_bin" ]] || { echo "Create the Demo Python environment first" >&2; exit 1; }
if curl -fsS --max-time 3 http://127.0.0.1:8081/health >/dev/null 2>&1; then
    if [[ "${TAPAY_REQUIRE_COLD_START:-0}" == 1 ]]; then
        echo "Existing model service detected during the cold install" >&2
        exit 1
    fi
else
    [[ -x "$binary" && -r "$model" ]] || { echo "Missing HIP llama-server or GGUF; set TAPAY_LLAMA_SERVER and TAPAY_MODEL_FILE" >&2; exit 1; }
    mkdir -p logs
    "$binary" -m "$model" --host 127.0.0.1 --port 8081 --alias Qwen3-8B -ngl 99 -c 65536 -np 2 --jinja --reasoning off --chat-template-kwargs '{"enable_thinking":false}' >logs/llama.log 2>&1 &
    model_pid=$!
    trap 'kill "$model_pid" 2>/dev/null || true' EXIT
    for ((i=0;i<600;i++)); do
        kill -0 "$model_pid" 2>/dev/null || { tail -20 logs/llama.log >&2; exit 1; }
        if curl -fsS --max-time 2 http://127.0.0.1:8081/health >/dev/null 2>&1; then break; fi
        sleep 1
    done
fi
curl -fsS --max-time 5 -H "Authorization: Bearer $TAPAY_LOCAL_MODEL_KEY" http://127.0.0.1:8081/v1/models | "$python_bin" -c 'import json,sys; sys.exit(0 if any(m.get("id")=="Qwen3-8B" for m in json.load(sys.stdin)["data"]) else "Expected Qwen3-8B on port 8081")'
printf 'Open %sproxy/8769/ on the AUP site\n' "${JUPYTERHUB_SERVICE_PREFIX:-/}"
"$python_bin" -B web_server.py --aup --config config/llm.aup.ini
