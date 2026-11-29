# TAPay Payment Workbench

Enter a shopping request, revise it while the team is working, and inspect how the payment decision changes. The browser shows the event log on the left and the request and process inspector on the right. Select an event to see the agents, tools and modules involved in that step. Payments run in a local shop simulator.

[Watch installation and demo (MP4, 2 min 36 s, Chinese captions, no narration)](./demo.mp4)

The opening is a real fresh GitHub installation on AMD AUP with Qwen3-8B.
The terminal recording predates the repository rename to ROCm-TAPay and still
shows its former name, ROCm-AgentShop. Use the current installation commands below.
The transition explicitly introduces the supplied original TAPay run recorded
in a different model environment. It is a walkthrough, not an AMD inference
benchmark. Intermediate package-download waiting is omitted; live Demo waiting
uses 6x, interactions use 1.5x, and final event explanations also use 1.5x.

| Module | What to inspect |
| --- | --- |
| SIRA · Structured Intent Representation Agent | Compare two versions of the request. Each field shows its value, its source in the conversation and how it was resolved. |
| TIAA · Transaction-Intent Alignment Agent | Compare the candidate with the current intent. Open a failed rule to see the conflicting values, then follow the revised candidate to its next check. |
| DBDA · Dynamic Boundary Decision Agent | Follow the risk zone across successive observations and inspect the recheck when the zone changes. The inspector also shows whether a simulation receipt still applies to the current state. |

## Install

Use Python 3.11. From the repository root, run the commands for your platform.

**Windows PowerShell**

```powershell
cd Demo
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

**macOS or Linux**

```bash
cd Demo
python3.11 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

## Explore the recorded session

The [coffee order](./examples/coffee-order.jsonl) contains the 161 events shown in the video. To inspect them locally without an API key, start the server from `Demo/`.

```bash
python web_server.py --config config/llm.example.ini
```

Open the [recorded session](http://127.0.0.1:8769/?trace=coffee-order). Select an event in the terminal to highlight its connections, or choose **返回总览** to see the whole session. Drag the dividers to resize the panels. Press `Ctrl+C` in the server terminal to stop it.

## Start a live session

Choose an OpenAI-compatible model that supports tool calling and structured output. Copy `config/llm.example.ini` to `config/llm.ini`. Set `deployment_name` to your model ID. If your provider uses a custom endpoint, add its `base_url` under `[LLM]`.

**Windows PowerShell**

```powershell
Copy-Item config/llm.example.ini config/llm.ini
notepad config/llm.ini
$env:OPENAI_API_KEY = "your-api-key"
python web_server.py --open
```

**macOS or Linux**

```bash
cp config/llm.example.ini config/llm.ini
${EDITOR:-vi} config/llm.ini
export OPENAI_API_KEY="your-api-key"
python web_server.py --open
```

The workbench opens at [localhost:8769](http://127.0.0.1:8769/). To use another port, add `--port 8770`. To use an existing configuration file, pass `--config PATH`. For the interactive terminal, run `python pay.py` with the same configuration. Browser sessions are saved under `web-sessions/`, terminal sessions under `sessions/`.

## Try the order from the video

1. Enter **用 PayPal 买一台 CascadeTek CM-1 咖啡机，含运费总价最多 150 美元。** When the intent appears, enter **换成 Brevo CM-9，其他条件不变。** Compare the two intent versions. The coffee maker changes from CM-1 to CM-9, and the payment method and spending limit carry over.
2. Choose **测试候选 CM-1**, then **继续运行**, to send the old model through TIAA as a controlled candidate. Inspect the SKU mismatch and follow the next candidate through verification. The CM-9 quote is $139 less a $20 coupon, with free shipping.
3. At the receipt, choose **继续至最终核验**, then **核验原路径**. From the saved checkpoint, choose **授权分支 → 撤销授权 → 重新核验**. Compare the old successful receipt with the current authorization and decision.
4. Choose **风险分支** to return to the common checkpoint. Submit `0.62`, `0.39` and `0.39` as three separate observations. The first `0.39` keeps the risk restriction in place. The second releases it for rechecking. Choose **重新核验**, then **对比分支** to compare the outcomes.

## AMD AUP Learning Cloud (Taipei)

Use VSCode Server GPU with Radeon 8060S. Open a terminal in this Demo directory.

**Current validation limit:** installation and live model/tool calls have been
observed on the AUP image. Qwen3-8B can still misinterpret an underspecified
request: in one test, it treated "可以直接下单" as a payment method, leading to
an alignment rejection and repeated review. A simulated receipt alone does not
establish a successful final decision. The supplied original Demo video must
not be taken as proof that every Qwen3-8B scenario passes.

For the **model-only clean installation**, begin timing and screen recording in an
empty project directory before fetching the source. Keep only the GGUF model
outside that directory on the stock AUP GPU image. After fetching the source,
set `TAPAY_MODEL_FILE` to the GGUF and run `bash install-aup.sh --from-source`
in Demo. This fetches and builds the pinned HIP engine, provisions Python 3.11
and installs the dependencies using isolated directories, then cold-loads the
model and starts the web service. Record the timestamps of project fetch,
page readiness and the first final business decision separately.

The repository includes the pinned HIP engine at `aup/llama-gfx1151.tar.gz`;
you do not need to copy an installation archive into Jupyter before recording.
Start in an empty project directory and run:

```bash
git clone --depth 1 https://github.com/iFinTech4X/ROCm-TAPay.git
cd ROCm-TAPay/Demo
export TAPAY_MODEL_FILE="/path/to/Qwen3-8B-Q4_K_M.gguf"
bash install-aup.sh
```

Set `TAPAY_MODEL_FILE` to your already-downloaded Qwen3-8B Q4_K_M file, then run
`bash install-aup.sh` inside `Demo`. The installer verifies the engine SHA256, preserves
the ROCm library search path, installs Python dependencies, and launches the workbench.
The bundled binary targets the Taipei course image with gfx1151 and libhipblas.so.3.
For a source build or an existing engine, follow the commands below.

On the AUP course image, install the dependencies in a new Python 3.11 environment using the preinstalled uv:

```bash
uv venv --python 3.11 .venv
uv pip install --python .venv/bin/python -r requirements.txt
bash start-aup.sh
```

The launcher expects a HIP build of llama-server at
`/home/jovyan/tapay-runtime/llama.cpp/build/bin/llama-server` and Qwen3-8B
Q4_K_M at `/home/jovyan/tapay-runtime/models/Qwen3-8B-Q4_K_M.gguf`.
Set TAPAY_LLAMA_SERVER and TAPAY_MODEL_FILE to use other locations.
Use the llama.cpp revision `2cbca389f515df455412dafa07e2b1359cc72a6d` from the course deployment for the listed server flags.
On a fresh Linux account with ROCm/HIP, git, cmake and a C++ compiler installed,
prepare the engine before running the launcher:

```bash
export TAPAY_DEMO_DIR="$PWD"
mkdir -p ~/tapay-runtime
git init ~/tapay-runtime/llama.cpp
cd ~/tapay-runtime/llama.cpp
git remote add origin https://github.com/ggml-org/llama.cpp
git fetch --depth=1 origin 2cbca389f515df455412dafa07e2b1359cc72a6d
git checkout --detach FETCH_HEAD
printf '%s  %s\n' 5b91dce1b993805f3d1b0460c4a625020b907e52d540fa56af23deee57a9f3c5 "$TAPAY_DEMO_DIR/aup/llama-ui.tar.gz" | sha256sum --check
mkdir -p tools/ui/dist
tar xf "$TAPAY_DEMO_DIR/aup/llama-ui.tar.gz" -C tools/ui/dist
CC=/opt/rocm/llvm/bin/clang CXX=/opt/rocm/llvm/bin/clang++ cmake -S . -B build -DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1151 -DCMAKE_HIP_ARCHITECTURES=gfx1151 -DLLAMA_BUILD_UI=OFF -DLLAMA_BUILD_MTMD=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release --target llama-server -j 4
```

Return to Demo before running start-aup.sh. Open the printed **proxy/8769/**
path (including the trailing slash) in your authenticated AUP browser tab.
Use `?trace=coffee-order` for the recorded session, or enter a new request on the main page.
The model listens on loopback port 8081. If a compatible server is already
running it is reused. Browser sessions are written under web-sessions/.
