# ViNano MCP 服务

[English](README.md) · [vinano.ai 接入说明](https://vinano.ai/mcp-server) · [Agent 使用说明（SKILL.md）](SKILL.md)

[ViNano AI](https://vinano.ai) 提供的**远程 MCP 服务，用于 AI 生图、改图、GIF 动图和视频生成**。Claude、Cursor、VS Code、Codex 等任何支持 MCP 的客户端接入后，都可以直接调用你 ViNano 账号可用的图片模型（如 Nano Banana、GPT Image，含 GPT Image 2.6 GIF）和网站上的全部视频模型（如 Veo 3.1、Seedance、Kling、Wan、MiniMax H3、Grok Imagine）。每次扣积分之前都会先报价。

| | |
| --- | --- |
| 接入地址 | `https://mcp.vinano.ai/api/mcp` |
| 传输方式 | Streamable HTTP（协议 `2026-07-28`、`2025-11-25`） |
| 认证 | OAuth 2.1（动态客户端注册 + S256 PKCE），或有效期可选的自动化密钥 |
| 官方 Registry | `ai.vinano/mcp` |
| 服务说明卡 | [`/.well-known/mcp/server-card.json`](https://mcp.vinano.ai/.well-known/mcp/server-card.json) · [本仓库快照](docs/server-card.json) |
| 谁能用 | 至少完成过一次付款的 ViNano 账号，以及 Team / API 白名单账号 |

本仓库只放公开文档、客户端配置示例和 Registry 登记信息。服务由我们托管，不需要安装，也不需要自己部署。

## 工具

| 工具 | 权限 | 作用 | 扣积分 |
| --- | --- | --- | --- |
| `list_models` | `models:read` | 可用的图片模型（含 GIF 模型）和积分价格 | 否 |
| `list_video_models` | `models:read` | 视频模型的模式、时长、分辨率、画幅、各类参考素材上限、`reference_usage` 和价格 | 否 |
| `get_balance` | `credits:read` | 当前积分和本连接的消费上限 | 否 |
| `prepare_upload` | `assets:write` | 生成一次性的 5 分钟上传地址，用来上传参考素材：JPEG/PNG/WebP 图片（最大 10 MiB）、MP4/MOV 视频（最大 50 MiB）、MP3/WAV 音频（最大 15 MiB） | 否 |
| `quote_image` | `images:create` | 校验图片参数，返回 2 分钟内有效的报价 | 否 |
| `generate_image` | `images:create` | 按报价提交一次文生图 | 是（按报价） |
| `edit_image` | `images:create` | 用已上传的图片按报价提交一次改图 | 是（按报价） |
| `quote_video` | `videos:create` | 校验视频参数，返回报价，并补全默认时长和分辨率 | 否 |
| `generate_video` | `videos:create` | 按报价提交一次文生视频、首帧/首尾帧视频或参考素材视频 | 是（按报价） |
| `get_task` | `tasks:read` | 任务状态、结果，以及实际扣除和退还的积分 | 否 |
| `get_asset` | `tasks:read` | 读取一个结果文件（图片，或视频 `video/mp4`） | 否 |

模型和价格会变，不要写死，以 `list_models` / `list_video_models` 返回的为准。完整参数见 [docs/server-card.json](docs/server-card.json)。

## 视频参考素材

`list_video_models` 里每个视频模型都会给出 `max_reference_images`、`max_reference_videos`、`max_reference_audios`、`max_reference_assets`（一个任务最多 12 个文件），以及说明图片用法的 `reference_usage`：

| `reference_usage` | 含义 |
| --- | --- |
| `first_frame` | 唯一一张图作首帧 |
| `first_last_frames` | 第 1 张作首帧，可选第 2 张作尾帧 |
| `subject_references` | 1–3 张主体/风格参考，不作帧 |
| `references` | 每张图都作主体/风格参考 |
| `frames_or_references` | 只传一到两张图时作首尾帧；三张及以上或带视频/音频参考时全部作参考 |

只有上限允许的模型才能上传视频或音频，图片工具只接受图片。上传时要带正确的 `Content-Length`。上传的素材保留 7 天。

## 接入

需要一个付过款的 ViNano 账号（[价格](https://vinano.ai/pricing)）。第一次连接时客户端会打开 ViNano 授权页，在那里确认权限，并为这个连接设置单次和每日的积分上限。

```bash
claude mcp add --transport http vinano https://mcp.vinano.ai/api/mcp
```

- **Claude（网页版 / 桌面版）**：设置 → Connectors → 添加自定义连接器，URL 填 `https://mcp.vinano.ai/api/mcp`
- **Cursor / VS Code / Codex**：见 [examples/](examples/) 里的配置文件

不同客户端版本的菜单名称可能不同，支持远程 Streamable HTTP + OAuth 的客户端都可以接入。

## 认证

- **OAuth（推荐）**：授权 30 天有效，可以随时在 [vinano.ai/mcp](https://vinano.ai/mcp) 撤销。
- **自动化密钥**：给无人值守的 Agent 用。在 [vinano.ai/mcp](https://vinano.ai/mcp) 创建，可以选权限、积分上限和 1～90 天有效期。密钥只显示一次，用 `Authorization: Bearer <密钥>` 发送，放在环境变量里，不要提交进代码仓库。
- 账号 UUID（旧 REST API 密钥）和浏览器 Cookie 都**不能**用于 MCP。

## 直接用 HTTP 调用

每个工具都可以用 `POST https://mcp.vinano.ai/api/agent/v1/{工具名}` 调用：参数用 JSON，令牌或密钥和 MCP 相同，权限和预算规则也相同。示例见 [examples/rest.sh](examples/rest.sh)。

## 积分与安全

- 报价免费，2 分钟内有效，一个报价只能提交一次。
- 每次提交都要带固定的 `idempotency_key`（8～128 个字符）。用同一个 key 和报价重试，不会重复生成，也不会重复扣积分。
- 返回 `uncertain` 时，用 `get_task` 继续查同一个任务，不要换一个 key 重新提交。
- 每个连接的单次和每日积分上限由服务端执行，每日额度在 UTC 0 点重置。
- 生成失败按网站原有规则退积分，`get_task` 会返回已确认的扣除、退还和实际消耗积分。
- MCP 不另收费，价格和网站一致。

## 链接

- 官网：<https://vinano.ai>
- MCP 接入说明：<https://vinano.ai/mcp-server>
- 连接与密钥管理：<https://vinano.ai/mcp>
- 客服：support@vinano.ai

## 许可

本仓库的文档和示例按 [MIT License](LICENSE) 开放。使用托管服务需遵守 ViNano [服务条款](https://vinano.ai/terms-of-service)。
