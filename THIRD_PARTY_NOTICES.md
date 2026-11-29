# Third party notices

The payment workbench under `Demo/` adapts `MAS-Fintech/TAPay`, revision
`54d2fd1cfa506e4050d16e3e7af479e2dfd508db`, for the AUP port proxy,
ROCm/HIP inference and local Qwen tool calling. `Demo/aup/` includes the
gfx1151 llama.cpp server libraries and its matching UI resources from
llama.cpp revision `2cbca389f515df455412dafa07e2b1359cc72a6d`.
Distribution notices for the engine are in [Demo/aup/licenses](Demo/aup/licenses).
Model weights are obtained separately.

## TalkHier

- Project: https://github.com/sony/talkhier
- Paper: https://arxiv.org/abs/2502.11098
- Authors: Zhao Wang, Sota Moriyama, Wei-Yao Wang, Briti Gangopadhyay, Shingo Takamatsu.
- License: Creative Commons Attribution-NonCommercial 4.0 International.
- Full attribution, modification notice and license: [LICENSE-TalkHier.txt](LICENSE-TalkHier.txt).

TAPay extends this collaboration implementation with structured intent, transaction alignment and dynamic decision checks. ROCm-TAPay provides the browser workbench, session workers, local Qwen adapter, ROCm/HIP deployment and event inspection under `Demo/`. The earlier React shopping application is retained under `app/` and `frontend/`. Source checksums for its research modules are recorded in `vendor/SOURCE.json`.

Upstream and derived material retain the CC BY-NC 4.0 noncommercial terms.

## Runtime components

- [llama.cpp](https://github.com/ggml-org/llama.cpp) — MIT licensed inference engine. `Demo/aup/` contains the pinned HIP runtime bundle, and the installation script also provides a source-build option.
- [Qwen3-8B-GGUF](https://huggingface.co/Qwen/Qwen3-8B-GGUF) — official model distribution, downloaded separately under the terms in its model card and license.
- React, FastAPI, LangGraph, LangChain, Lucide and other dependencies are installed through their package managers and retain their respective licenses. Lock files retain package metadata.
