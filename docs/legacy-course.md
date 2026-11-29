# 早期课程商城

`app/`和`frontend/`保留早期中文购物商城。该实现使用React、FastAPI和SQLite，包含20款以人民币计价的虚构商品。用户可以查询、确认和修改购买要求，查看沙盒订单及角色事件。

## 安装

使用Python 3.11或3.12、Node.js 22.6及以上版本，以及支持工具调用的模型服务。从仓库根目录运行。

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -e '.[test]'
cp .env.example .env
cd frontend
npm ci
npm run build
cd ..
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Windows使用 `.venv\Scripts\activate` 激活环境，使用 `Copy-Item .env.example .env` 复制配置。浏览器打开 `http://127.0.0.1:8000`，默认模型地址为 `http://127.0.0.1:8081/v1`。

AMD课程环境的早期启动入口为 `scripts/start-cloud.sh`。该脚本使用上下文32768和单模型槽，应用端口为8000。引擎、模型和运行目录可通过 `TAPAY_LLAMA_SERVER`、`TAPAY_MODEL_FILE` 和 `TAPAY_RUNTIME_DIR` 配置。

## 交互示例

输入“帮我买个耳机，价格230左右”查看商品推荐。选中候选并发送页面给出的确认文本，可以观察意图和授权更新。在报价后、提交前，通过演示控制改变A01商品的价格或库存，再查看重新核验与订单结果。

系统支持同一商品每单1至10件、连续购物任务、取消、重复请求去重和SSE事件重连。每个会话保存独立的库存与钱包。

## 检查命令

```bash
python -m pytest -q -p no:cacheprovider
python scripts/verify_source.py
cd frontend
npm test
npm run build
```

启动模型和应用后，可保存真实模型的任务记录。

```bash
VALIDATION_BASE=http://127.0.0.1:8000 python scripts/validate_hierarchy.py my-validation
python scripts/audit_live_hierarchy.py artifacts/my-validation
```

## 已有记录

早期release4记录了14个Qwen功能场景、51项受控后端检查和12项结构图关系检查。场景覆盖商品推荐、候选确认、预算解释、需求修改、价格和库存变化、授权失效、多件费用及取消。

2026年10月30日的环境记录采用Qwen3-8B Q4_K_M、llama.cpp HIP和Radeon 8060S。20次调用的生成速度中位数为38.52 token/s，非取消功能场景的端到端耗时中位数为80.02秒。

后续改进集中在推荐价格偏差的表述、角色调用耗时和中断任务恢复。当前 `Demo/` 工作台的部署与运行结果见[评测记录](validation.md)。
