# ViNano MCP Server

[![MCP Registry](https://img.shields.io/badge/MCP%20Registry-ai.vinano%2Fmcp-6f42c1)](https://registry.modelcontextprotocol.io/v0/servers?search=ai.vinano)
[![Transport](https://img.shields.io/badge/transport-Streamable%20HTTP-0a7ea4)](#connect)
[![Auth](https://img.shields.io/badge/auth-OAuth%202.1%20%2B%20PKCE-2ea44f)](#authentication)

**Remote MCP server for AI image generation, image editing, animated GIFs and video generation**, hosted by [ViNano AI](https://vinano.ai). Let Claude, Cursor, VS Code, Codex or any MCP client create images and videos with the models available to your ViNano account (image models such as Nano Banana and GPT Image, including GPT Image 2.6 GIF; every video model on the website, such as Veo 3.1, Seedance, Kling, Wan, MiniMax H3 and Grok Imagine), with a credit quote before every paid action.

[简体中文](README.zh-CN.md) · [Setup guide on vinano.ai](https://vinano.ai/mcp-server) · [Agent instructions (SKILL.md)](SKILL.md)

| | |
| --- | --- |
| Endpoint | `https://mcp.vinano.ai/api/mcp` |
| Transport | Streamable HTTP (protocol `2026-07-28`, `2025-11-25`) |
| Authentication | OAuth 2.1 with dynamic client registration and S256 PKCE, or an expiring automation key |
| Registry name | `ai.vinano/mcp` ([official MCP Registry](https://registry.modelcontextprotocol.io)) |
| Discovery card | [`/.well-known/mcp/server-card.json`](https://mcp.vinano.ai/.well-known/mcp/server-card.json) · [snapshot](docs/server-card.json) |
| Who can use it | Any ViNano account with at least one completed purchase, plus Team / API-whitelist accounts |

This repository holds the public documentation, client configuration examples and the registry entry. The server is a hosted service; there is nothing to install or self-host.

## Tools

| Tool | Scope | What it does | Costs credits |
| --- | --- | --- | --- |
| `list_models` | `models:read` | Image models you can use (including the GIF model) and their credit prices | No |
| `list_video_models` | `models:read` | Video models with modes, durations, resolutions, aspect ratios, per-kind reference limits, `reference_usage` and prices | No |
| `get_balance` | `credits:read` | Current credits and this connection's spending policy | No |
| `prepare_upload` | `assets:write` | Single-use, five-minute upload URL for a reference file: JPEG/PNG/WebP image (max 10 MiB), MP4/MOV video (max 50 MiB) or MP3/WAV audio (max 15 MiB) | No |
| `quote_image` | `images:create` | Validate an image request and return a two-minute quote | No |
| `generate_image` | `images:create` | Submit a text-to-image quote once | Yes (quoted) |
| `edit_image` | `images:create` | Submit an image-edit quote using your uploaded images | Yes (quoted) |
| `quote_video` | `videos:create` | Validate a video request and return a two-minute quote with duration/resolution filled in | No |
| `generate_video` | `videos:create` | Submit a text-to-video, first/last-frame or reference video quote once | Yes (quoted) |
| `get_task` | `tasks:read` | Status, result assets and the actual charged / refunded credits of your task | No |
| `get_asset` | `tasks:read` | One result asset (images, or `video/mp4` for videos) | No |

Models and prices change over time, so they are never hard-coded: always read them from `list_models` / `list_video_models`. Full input schemas are in [docs/server-card.json](docs/server-card.json).

**Image flow:** `list_models` → (`prepare_upload` for edits) → `quote_image` → `generate_image` or `edit_image` → `get_task` → `get_asset`

**Video flow:** `list_video_models` → (`prepare_upload` for reference images, videos or audio) → `quote_video` → `generate_video` → poll `get_task` (videos usually take a few minutes) → `get_asset`

## Reference files for video

Each video model in `list_video_models` reports `max_reference_images`, `max_reference_videos`, `max_reference_audios` and `max_reference_assets` (up to 12 files in one task), plus `reference_usage`, which says how images are used:

| `reference_usage` | Meaning |
| --- | --- |
| `first_frame` | The single image is the first frame |
| `first_last_frames` | Image 1 is the first frame, optional image 2 the last frame |
| `subject_references` | 1–3 subject/style references, not frames |
| `references` | Every image is a subject/style reference |
| `frames_or_references` | One or two images and nothing else are first/last frames; three or more images, or any video/audio reference, are references |

Upload video or audio only for a model whose limits allow it; image tools accept only images. Upload with a correct `Content-Length` header.

## Connect

You need a ViNano account with a completed purchase ([pricing](https://vinano.ai/pricing)). On first connection your client opens the ViNano consent page, where you approve the scopes and set a per-task and daily credit limit for that connection.

**Claude Code**

```bash
claude mcp add --transport http vinano https://mcp.vinano.ai/api/mcp
```

**Claude (claude.ai / Claude Desktop)**: Settings → Connectors → Add custom connector → URL `https://mcp.vinano.ai/api/mcp`.

**Cursor** (`~/.cursor/mcp.json`)

```json
{
  "mcpServers": {
    "vinano": { "url": "https://mcp.vinano.ai/api/mcp" }
  }
}
```

**VS Code** (`.vscode/mcp.json`)

```json
{
  "servers": {
    "vinano": { "type": "http", "url": "https://mcp.vinano.ai/api/mcp" }
  }
}
```

**Codex** (`~/.codex/config.toml`, then `codex mcp login vinano`)

```toml
[mcp_servers.vinano]
url = "https://mcp.vinano.ai/api/mcp"
```

More copies in [examples/](examples/). Any client that supports remote Streamable HTTP servers with OAuth should work; menu names can differ between client versions.

## Authentication

- **OAuth (recommended):** dynamic client registration, S256 PKCE, audience-bound tokens and refresh. Grants expire after 30 days and can be revoked at any time on [vinano.ai/mcp](https://vinano.ai/mcp).
- **Automation key:** for unattended agents, create a key on [vinano.ai/mcp](https://vinano.ai/mcp) with the scopes, credit limits and a 1–90 day expiry you choose. It is shown once; send it as `Authorization: Bearer <key>` ([example](examples/automation-key.mcp.json)). Keep it in an environment variable, never in a committed file.
- Your account UUID (the old REST API key) and browser cookies are **not** accepted by the MCP endpoint.

## Direct HTTP

Every tool is also available as `POST https://mcp.vinano.ai/api/agent/v1/{tool}` with JSON arguments and the same Bearer token or key, under the same scopes and budgets. See [examples/rest.sh](examples/rest.sh).

## Credits, budgets and safety

- Quotes are free and expire after two minutes. A quote funds at most one task.
- Every submission needs a stable `idempotency_key` (8–128 characters). Retrying with the same key and quote never creates a second task or a second charge.
- If a response is `uncertain`, keep polling that task with `get_task`; do not submit a replacement.
- Per-connection per-task and daily credit limits are enforced by the server. Daily budgets reset at 00:00 UTC.
- Failed generations follow ViNano's normal refund rules; `get_task` reports the confirmed `charged`, `refunded` and `net` credits.
- MCP adds no surcharge: the same model prices as the website apply.
- Uploaded reference handles last seven days.

## Example prompts for your agent

- "Using ViNano, list the image models and their prices, then generate a 16:9 poster of a lighthouse at dawn with the cheapest model. Tell me the quote before generating."
- "Upload `product.png` to ViNano and change the background to a marble kitchen counter."
- "Make a 5-second 720p video of a paper boat drifting down a rainy street with a ViNano video model under 150 credits."

## Links

- Website: <https://vinano.ai>
- MCP setup guide: <https://vinano.ai/mcp-server>
- Connections and automation keys: <https://vinano.ai/mcp>
- Agent auth notes: <https://vinano.ai/auth.md>
- REST API (OpenAPI): <https://vinano.ai/openapi.json>
- Support: support@vinano.ai

## License

The documentation and examples in this repository are released under the [MIT License](LICENSE). Use of the hosted service is subject to the ViNano [Terms of Service](https://vinano.ai/terms-of-service).
