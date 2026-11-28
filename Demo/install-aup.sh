#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${TAPAY_MODEL_FILE:=/home/jovyan/tapay-runtime/models/Qwen3-8B-Q4_K_M.gguf}"
[[ -r "$TAPAY_MODEL_FILE" ]] || { echo "Set TAPAY_MODEL_FILE to the downloaded Qwen3-8B Q4_K_M GGUF." >&2; exit 1; }
pkg="${TAPAY_ENGINE_ARCHIVE:-aup/llama-gfx1151.tar.gz}"
export UV_CACHE_DIR="${UV_CACHE_DIR:-$PWD/.aup-cold/uv-cache}"
export UV_PYTHON_INSTALL_DIR="${UV_PYTHON_INSTALL_DIR:-$PWD/.aup-cold/python}"
export UV_MANAGED_PYTHON=true
if [[ "${1:-}" == "--from-source" ]]; then
    for path in .venv .aup-engine .aup-cold; do
        [[ ! -e "$path" ]] || { echo "Clean install requires a fresh checkout: $path exists" >&2; exit 1; }
    done
    python3 - <<'PY'
import socket
for port in (8081, 8769):
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", port))
PY
    mkdir -p .aup-cold
    engine="$PWD/.aup-cold/llama.cpp"
    git init -q "$engine"
    git -C "$engine" remote add origin https://github.com/ggml-org/llama.cpp
    git -C "$engine" fetch --depth=1 origin 2cbca389f515df455412dafa07e2b1359cc72a6d
    git -C "$engine" checkout -q --detach FETCH_HEAD
    printf '%s  %s\n' 5b91dce1b993805f3d1b0460c4a625020b907e52d540fa56af23deee57a9f3c5 aup/llama-ui.tar.gz | sha256sum --check
    mkdir -p "$engine/tools/ui/dist"
    tar xf aup/llama-ui.tar.gz -C "$engine/tools/ui/dist"
    CC=/opt/rocm/llvm/bin/clang CXX=/opt/rocm/llvm/bin/clang++ cmake -S "$engine" -B "$engine/build" -DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1151 -DCMAKE_HIP_ARCHITECTURES=gfx1151 -DLLAMA_BUILD_UI=OFF -DLLAMA_BUILD_MTMD=OFF -DGGML_CCACHE=OFF -DCMAKE_BUILD_TYPE=Release
    cmake --build "$engine/build" --config Release --target llama-server -j 4
    export TAPAY_LLAMA_SERVER="$engine/build/bin/llama-server"
    export TAPAY_REQUIRE_COLD_START=1
elif [[ -n "${1:-}" ]]; then
    echo "Usage: bash install-aup.sh [--from-source]" >&2; exit 2
elif [[ -z "${TAPAY_LLAMA_SERVER:-}" ]]; then
    printf '%s  %s\n' 76c4596cf5fe0f1d87a7ca649614b724daa2cb205d13199dedb7f3523558bbf8 "$pkg" | sha256sum --check
    mkdir -p .aup-engine
    tar xf "$pkg" -C .aup-engine
    export TAPAY_LLAMA_SERVER="$PWD/.aup-engine/llama-server"
fi
export TAPAY_MODEL_FILE LD_LIBRARY_PATH="$(dirname "$TAPAY_LLAMA_SERVER"):${LD_LIBRARY_PATH:-/opt/rocm/lib}"
uv python install 3.11
uv venv --allow-existing --python 3.11 .venv
uv pip install --python .venv/bin/python -r requirements.txt
exec bash start-aup.sh
