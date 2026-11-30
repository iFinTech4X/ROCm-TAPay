# TAPay Payment Workbench

Enter a shopping request, revise it while the team is working, and inspect how the payment decision changes. The browser shows the event log, the current request and a process inspector. Select an event to see its agents, tools, intent fields and verification results. Transactions use a local shop simulator.

[Installation and demo video](demo.mp4) · [中文项目说明](../README.md) · [AMD deployment](../docs/amd-deployment.md) · [Evaluation records](../docs/validation.md)

The 2 min 36 s video shows an AMD AUP installation followed by an original TAPay session. The model environment is identified in each segment. The recorded session is also available in the workbench.

## Installation guide

Use Python 3.11. From the repository root, create an environment in `Demo/` and install the dependencies.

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

**AMD AUP Learning Cloud**

Select VSCode Server GPU with Radeon 8060S. Set the path to the downloaded Qwen3-8B Q4_K_M model and run the installer.

```bash
git clone --depth 1 https://github.com/iFinTech4X/ROCm-TAPay.git
cd ROCm-TAPay/Demo
export TAPAY_MODEL_FILE="/path/to/Qwen3-8B-Q4_K_M.gguf"
bash install-aup.sh
```

The installer verifies the bundled precompiled HIP engine, prepares Python 3.11 and its dependencies, and starts the model and web services. Open the printed `proxy/8769/` path in the authenticated AUP browser. Source-build instructions and configuration details are in the [deployment guide](../docs/amd-deployment.md).

## Recorded session playback

The [coffee-order trace](examples/coffee-order.jsonl) contains 161 events. Start the server from `Demo/`.

```bash
python web_server.py --config config/llm.example.ini
```

Open [the recorded session](http://127.0.0.1:8769/?trace=coffee-order). Select an event to inspect the related roles, fields and tools. Choose **返回总览** to see the full session. Drag the dividers to adjust the panels. Press `Ctrl+C` in the server terminal to stop it.

## Live session configuration

Choose an OpenAI-compatible model with tool calling and structured output. Copy `config/llm.example.ini` to `config/llm.ini`, set `deployment_name`, and set `base_url` when using a custom endpoint.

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

The workbench opens at [localhost:8769](http://127.0.0.1:8769/). Use `--port 8770` to select another port or `--config PATH` to use an existing configuration. For the terminal interface, run `python pay.py`. Browser sessions are saved under `web-sessions/` and terminal sessions under `sessions/`.

## Coffee order examples

1. Enter **用PayPal买一台CascadeTek CM-1咖啡机，含运费总价最多150美元。** When the intent appears, enter **换成Brevo CM-9，其他条件不变。** Compare the versions. The product changes while the payment method, quantity and budget carry over.
2. Choose **测试候选CM-1**, then **继续运行**. Inspect the SKU mismatch and follow the revised candidate through verification. CM-9 costs $139 with a $20 coupon and free shipping, giving a simulated total of $119.
3. At the receipt, choose **继续至最终核验** and **核验原路径**. Open the authorization branch, choose **撤销授权**, then **重新核验**. Compare the authorization state, receipt and final decision.
4. Open the risk branch and submit `0.62`, `0.39` and `0.39` separately. The first low observation retains the hold, and the second releases it for rechecking. Choose **重新核验** and **对比分支** to inspect the outcomes.

| Module | What to inspect |
| --- | --- |
| SIRA | Current requirements, source text, strength, resolution and version changes |
| TIAA | Candidate fields, rule and semantic checks, differences and revisions |
| DBDA | Risk zones, minimum hold, current authorization and receipt validity |

## Evaluation results and troubleshooting

Given the AMD Ryzen AI Max+ PRO 395 platform configuration and time-limited instance sessions, large-scale method evaluation used the cloud GPT-6-luna API with 290 concurrent tasks. The AMD Qwen3-8B deployment was used for interactive workbench and functional validation.

The Qwen3-8B Q4_K_M model download took 11 min 21 s. A separate engine source-compilation measurement took 33 s. The default installer uses the bundled precompiled HIP engine. These preparation timings are separate from the installation record below, which used an already downloaded model and the precompiled engine.

One external user manually reproduced the full installation, deployment, and usage process from an empty project directory by following the README. The service port was available at 4 min 39 s, and the page was accessible at 4 min 45 s. The user then entered a coffee purchase request and obtained a $44.50 sandbox receipt. Separately, an earlier Qwen3-8B task log records a complete purchase ending in `EXECUTE`, with 14 model calls and an end-to-end duration of 218.92 s. Full settings and measurements are in [Evaluation records](../docs/validation.md).

Model calls account for most of the recorded waiting time. Ambiguous payment wording can produce repeated review, so inspect the payment-method field and its source when a task pauses there. A historical HTTP 400 case was traced to consecutive assistant messages. Normalizing the message format restored HTTP 200 and tool output in a targeted replay.

## Project files

| Path | Purpose |
| --- | --- |
| `web_server.py`, `web/` | HTTP service, browser interface and session inspection |
| `pay.py`, `live_session.py` | Interactive task execution and branch handling |
| `model/payment/` | Intent representation, alignment, dynamic decisions and tools |
| `model/multiagent/` | Hierarchical collaboration and model adapters |
| `shop.json` | Coffee products, account state and shopping environment |
| `examples/coffee-order.jsonl` | Recorded example |
| `install-aup.sh`, `start-aup.sh` | AUP installation and startup |

The project preserves the TalkHier attribution and CC BY-NC 4.0 license. See [LICENSE](../LICENSE) and [third-party notices](../THIRD_PARTY_NOTICES.md).
