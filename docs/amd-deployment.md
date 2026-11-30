# AMD AUP部署说明

本指南部署 `Demo/` 中的TAPay支付工作台。课程环境使用AMD AUP Learning Cloud的VSCode Server GPU，显卡为Radeon 8060S，GPU目标为gfx1151。模型采用Qwen3-8B Q4_K_M，推理后端为llama.cpp与ROCm HIP。

## 运行配置

| 项目 | 配置 |
| --- | --- |
| Python | 3.11 |
| 模型 | Qwen3-8B Q4_K_M，thinking关闭 |
| llama.cpp | `2cbca389f515df455412dafa07e2b1359cc72a6d` |
| 服务上下文 | 65536 |
| 模型槽位 | 2 |
| 模型接口 | `http://127.0.0.1:8081/v1` |
| 网页端口 | 8769 |
| 接口设置 | 温度0，请求超时180秒，重试2次 |

准备Qwen3-8B Q4_K_M的GGUF模型文件，模型来源见[官方模型页面](https://huggingface.co/Qwen/Qwen3-8B-GGUF)。AUP基础镜像提供Git、uv与ROCm。平台使用方法见[AUP Code Server说明](https://amdresearch.github.io/aup-learning-cloud/user-guide/code-server-guide.html)。

## 安装并启动

从空项目目录克隆仓库。将模型路径替换为当前环境中的实际位置。

```bash
git clone --depth 1 https://github.com/iFinTech4X/ROCm-TAPay.git
cd ROCm-TAPay/Demo
export TAPAY_MODEL_FILE="/path/to/Qwen3-8B-Q4_K_M.gguf"
bash install-aup.sh
```

安装器校验 `aup/llama-gfx1151.tar.gz`，解压预编译HIP引擎，建立项目内的Python环境并安装依赖，随后启动模型和网页服务。该引擎面向gfx1151与libhipblas.so.3。

终端打印访问路径后，在AUP已登录页面打开对应的 `proxy/8769/` 地址，保留末尾斜杠。输入咖啡机购买委托，可以查看意图解析、商品查询、交易模拟及最终决定。

## 从源码构建

在新的项目副本中使用相同的模型路径，运行以下命令。

```bash
bash install-aup.sh --from-source
```

脚本取得上表中的llama.cpp版本，用HIP和gfx1151编译 `llama-server`，配置Python依赖，并冷启动模型与网页。此方式使用 `.aup-cold/` 保存编译目录。切换GPU平台时，在构建设置中使用相应的GPU架构。

## 使用已有环境

已准备推理引擎时，可以单独安装Python依赖并运行启动器。

```bash
uv venv --python 3.11 .venv
uv pip install --python .venv/bin/python -r requirements.txt
export TAPAY_MODEL_FILE="/path/to/Qwen3-8B-Q4_K_M.gguf"
export TAPAY_LLAMA_SERVER="/path/to/llama-server"
export LD_LIBRARY_PATH="$(dirname "$TAPAY_LLAMA_SERVER"):${LD_LIBRARY_PATH:-/opt/rocm/lib}"
bash start-aup.sh
```

启动器默认从 `/home/jovyan/tapay-runtime/` 读取引擎和模型。`TAPAY_MODEL_FILE`、`TAPAY_LLAMA_SERVER` 和 `TAPAY_PYTHON` 分别指定模型、引擎和Python解释器。设置 `TAPAY_RUNTIME_DIR` 可以改变默认运行目录。

当前启动参数如下，完整命令由 `start-aup.sh` 管理。

```text
--host 127.0.0.1 --port 8081 --alias Qwen3-8B
-ngl 99 -c 65536 -np 2 --jinja --reasoning off
--chat-template-kwargs '{"enable_thinking":false}'
```

模型服务就绪后，启动器检查模型标识并运行 `web_server.py --aup --config config/llm.aup.ini`。浏览器会话写入 `web-sessions/`，模型启动输出保存在 `logs/llama.log`。

## 回放与停止

在网页地址后添加 `?trace=coffee-order` 可以查看示例会话。实时任务的事件保存在会话目录，页面支持按事件查看角色、工具和核验结果。

在启动终端按 `Ctrl+C` 停止网页服务；本脚本启动的模型进程随脚本退出清理，启动前已有的模型服务不会被清理。恢复云端实例或新开终端后，进入已安装的Demo目录，重新设置TAPAY_MODEL_FILE，再运行 `bash install-aup.sh`，由安装器恢复项目引擎路径和动态库路径后启动；不要对已有目录重复使用 `--from-source`。通过同一代理路径打开工作台。需要保留的会话与模型文件放在平台持久目录。

## 部署记录

Qwen3-8B Q4_K_M模型下载实测用时11分21秒。默认安装使用仓库随附的预编译HIP引擎；另一次自行编译引擎实测用时33秒。下载和编译分别计时，下面的4分39秒／4分45秒部署记录使用已下载模型与预编译引擎。

一名外部使用者按README从空项目目录手动完成安装、部署和使用验证，模型文件预先下载。服务端口在4分39秒时可用，网页在4分45秒时确认可访问。安装完成后输入咖啡机购买委托，取得44.50美元沙盒回执。完整操作与任务阶段耗时见[评测记录](validation.md)。

早期React商城的安装和8000端口入口见[早期课程版](legacy-course.md)。
