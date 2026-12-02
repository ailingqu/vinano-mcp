#!/usr/bin/env bash
# Direct HTTP equivalent of the MCP tools: POST https://mcp.vinano.ai/api/agent/v1/{tool}
# VINANO_MCP_KEY is an expiring automation key created at https://vinano.ai/mcp (or an OAuth access token).
set -euo pipefail
API=https://mcp.vinano.ai/api/agent/v1
AUTH="Authorization: Bearer ${VINANO_MCP_KEY:?set VINANO_MCP_KEY}"

# 1. Read models and balance (free)
curl -s -X POST "$API/list_models" -H "$AUTH" -H 'Content-Type: application/json' -d '{}'
curl -s -X POST "$API/get_balance" -H "$AUTH" -H 'Content-Type: application/json' -d '{}'

# 2. Quote a text-to-image task (free, valid for two minutes). Pick a model id from list_models.
QUOTE=$(curl -s -X POST "$API/quote_image" -H "$AUTH" -H 'Content-Type: application/json' \
  -d '{"input":{"model":"MODEL_ID_FROM_LIST_MODELS","prompt":"A ceramic mug with the word ViNano on a sunny desk","size":"1k","aspect_ratio":"1:1"}}')
echo "$QUOTE"

# 3. Submit the quote once (debits the quoted credits). Reuse the same idempotency_key when retrying.
#    curl -s -X POST "$API/generate_image" -H "$AUTH" -H 'Content-Type: application/json' \
#      -d '{"quote_id":"QUOTE_ID","idempotency_key":"my-first-image-0001"}'

# 4. Poll the task and read the result
#    curl -s -X POST "$API/get_task" -H "$AUTH" -H 'Content-Type: application/json' -d '{"task_id":"TASK_ID"}'
