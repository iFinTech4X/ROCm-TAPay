# 工作台实现

ROCm-TAPay把浏览器交互、层级协作、支付模块和本地推理服务组织为一个工作台。运行入口为 `Demo/web_server.py`，终端入口为 `Demo/pay.py`。

## 需求表达

`Demo/model/payment/sira/`包含意图结构、来源核验和支付方式解释。字段保存值、来源、确认状态及版本，要求保存类别、强度、单位与比较方向。用户修改部分需求后，系统更新受影响内容，并保留仍然有效的商品、数量、预算和付款要求。

## 交易核验

`Demo/model/payment/tiaa/verifier.py`核对当前意图、候选和工具证据。规则处理操作、参数、数值约束与状态，独立语义检查定位替换和遗漏。差异反馈交给后续修订，改变后的候选重新模拟并取得对应回执。

`verification_contract.py`组织执行证据，`environment.py`维护授权、报价和商品状态，`tools.py`提供商品查询与交易模拟。回执与候选、意图和环境版本共同参与最终核验。

## 动态决策

`Demo/model/payment/dbda/policy.py`维护风险区域，使用不同的进入、退出阈值及最小保持长度管理暂停和恢复。`runner.py`把状态变化与当前执行条件结合，输出执行、阻止或请求澄清。

## 层级协作与模型

`Demo/model/multiagent/agent_team.py`使用LangGraph组织生成、评议、修订和监督。`llama_adapter.py`保留角色身份、工具调用及结构化输出格式，将请求传给本地Qwen3-8B服务。

## 浏览器与会话

`Demo/web_server.py`提供HTTP接口，每个活动会话使用独立工作进程。`Demo/web/app.js`展示支付委托、事件和过程检查器。用户可以查看意图字段、候选差异、环境变化，以及授权和风险分支。

`Demo/live_session.py`组织交互过程和检查点，`console_io.py`记录事件。浏览器会话保存到 `web-sessions/`，终端会话保存到 `sessions/`。JSONL记录支持按事件回放，`examples/coffee-order.jsonl`提供一个完整示例。

## 主要功能

| 功能 | 实现位置 |
| --- | --- |
| 自然语言意图解析与版本更新 | `model/payment/sira/structurer.py` |
| 来源与取值检查 | `model/payment/sira/grounding.py` |
| 硬约束和软偏好表达 | `model/payment/sira/schema.py` |
| 商品查询与交易模拟 | `model/payment/tools.py` |
| 候选规则与语义核验 | `model/payment/tiaa/verifier.py` |
| 回执与当前状态匹配 | `model/payment/verification_contract.py` |
| 风险区域及保持控制 | `model/payment/dbda/policy.py` |
| 提交时执行判断 | `model/payment/runner.py` |
| 层级角色协作 | `model/multiagent/agent_team.py` |
| 本地模型接口适配 | `model/multiagent/llama_adapter.py` |
| 独立会话工作进程 | `web_server.py` |
| 需求修改及分支交互 | `live_session.py` |
| 事件记录与回放 | `console_io.py`、`web/app.js` |
| AMD环境安装与启动 | `install-aup.sh`、`start-aup.sh` |

表中路径均相对于 `Demo/`。架构图及可编辑PPT见 [figures](figures/)。
