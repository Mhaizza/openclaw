# OpenRouter Configuration

How to wire OpenRouter into OpenClaw-style agents: API keys, model routing, and example configs.

## Environment variables

Set these in `.env` or your shell profile. Never commit real keys.

| Variable | Required | Purpose |
|----------|----------|---------|
| `OPENROUTER_API_KEY` | Yes | Bearer token from [openrouter.ai/keys](https://openrouter.ai/keys) |
| `OPENROUTER_BASE_URL` | No | Default `https://openrouter.ai/api/v1` |
| `OPENROUTER_HTTP_REFERER` | Recommended | Site URL for OpenRouter rankings (e.g. `https://localhost`) |
| `OPENROUTER_APP_NAME` | Optional | App label sent in headers (e.g. `openclaw-dev`) |

**PowerShell (session)**

```powershell
$env:OPENROUTER_API_KEY = "sk-or-v1-..."
$env:OPENROUTER_HTTP_REFERER = "https://localhost"
```

**`.env` example**

```env
OPENROUTER_API_KEY=sk-or-v1-your-key-here
OPENROUTER_HTTP_REFERER=https://localhost
OPENROUTER_APP_NAME=openclaw
```

Verify with `scripts/check-env.ps1`.

## Model routing

OpenRouter uses provider/model IDs in the form `vendor/model-name`.

| Use case | Example model ID |
|----------|------------------|
| Fast / cheap | `openai/gpt-4o-mini` |
| Strong general | `anthropic/claude-3.5-sonnet` |
| Open-weight | `meta-llama/llama-3.1-70b-instruct` |

### Single default model

Point your client at OpenRouter’s OpenAI-compatible base URL and set one model:

```yaml
# agents/openrouter.yaml (example)
provider: openrouter
base_url: https://openrouter.ai/api/v1
api_key_env: OPENROUTER_API_KEY
model: anthropic/claude-3.5-sonnet
temperature: 0.7
max_tokens: 4096
```

### Fallback chain (app-level)

If your stack supports an ordered model list, try primary then fallback:

```json
{
  "models": [
    "anthropic/claude-3.5-sonnet",
    "openai/gpt-4o-mini"
  ],
  "provider": "openrouter"
}
```

On rate limit or 5xx, retry with the next model in the list.

## HTTP headers (OpenRouter-specific)

When calling the API directly, include:

```http
Authorization: Bearer $OPENROUTER_API_KEY
HTTP-Referer: $OPENROUTER_HTTP_REFERER
X-Title: $OPENROUTER_APP_NAME
```

Many SDKs map `api_key` + `base_url` only; add referer/title via client `default_headers` if supported.

## Minimal curl test

```bash
curl https://openrouter.ai/api/v1/chat/completions \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -H "Content-Type: application/json" \
  -H "HTTP-Referer: https://localhost" \
  -d '{
    "model": "openai/gpt-4o-mini",
    "messages": [{"role": "user", "content": "ping"}]
  }'
```

**Success:** HTTP 200, JSON with `choices[0].message.content`.

**Common failures:**

| Symptom | Likely cause |
|---------|----------------|
| 401 Unauthorized | Missing or invalid `OPENROUTER_API_KEY` |
| 402 / insufficient credits | Billing on OpenRouter dashboard |
| 404 model | Typo in model ID; check [openrouter.ai/models](https://openrouter.ai/models) |

## OpenAI-compatible client (Node example)

```javascript
import OpenAI from "openai";

const client = new OpenAI({
  baseURL: process.env.OPENROUTER_BASE_URL ?? "https://openrouter.ai/api/v1",
  apiKey: process.env.OPENROUTER_API_KEY,
  defaultHeaders: {
    "HTTP-Referer": process.env.OPENROUTER_HTTP_REFERER ?? "https://localhost",
    "X-Title": process.env.OPENROUTER_APP_NAME ?? "openclaw",
  },
});

const res = await client.chat.completions.create({
  model: "openai/gpt-4o-mini",
  messages: [{ role: "user", content: "Hello" }],
});
```

## Coexistence with OpenAI

You can keep both providers:

- `OPENAI_API_KEY` — direct OpenAI API
- `OPENROUTER_API_KEY` — routed multi-vendor access

Choose per workflow in agent config; do not assume one key works for both endpoints.

## Related

- Env check script: `scripts/check-env.ps1`
- Docker-side issues: `references/docker-debug.md`
- Orchestration: `references/mission-control-workflows.md`
