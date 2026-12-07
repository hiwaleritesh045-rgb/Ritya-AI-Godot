# AI Provider Configuration

> Status: design specification for Phase 3. The provider layer is not implemented yet. This document defines the contract the implementation and tests must satisfy.

Ritya uses a modular provider layer so new APIs can be added without touching UI code. No API keys, endpoints, or model IDs are hardcoded in the repository.

---

## 1. Providers

### Chat / code providers

| Provider ID | Use case | Default base URL |
|---|---|---|
| `openai_compatible` | OpenAI and compatible gateways | `https://api.openai.com/v1` |
| `openrouter` | OpenRouter catalog/routing | `https://openrouter.ai/api/v1` |
| `ollama` | Local Ollama | `http://localhost:11434/v1` |
| `lmstudio` | Local LM Studio | `http://localhost:1234/v1` |
| `llamacpp` | Local llama.cpp server | `http://localhost:8080/v1` |
| `custom` | Any OpenAI-compatible endpoint | user supplied |

OpenRouter is a thin adapter over `openai_compatible` that adds attribution headers and model metadata handling. Local providers require an API key only if the server enforces one (Ollama ignores it by default; use a placeholder).

### 3D generation providers

Text-to-3D services are asynchronous job APIs. Ritya ships a **generic job adapter** and provider presets. A preset is only labeled supported after it has been tested against the provider's current API.

```ini
[3d.<preset>]
enabled=false
base_url=""
submit_path=""
poll_path=""            ; may contain {job_id}
download_path=""        ; may contain {job_id} or come from poll response
auth_scheme="Bearer"    ; Bearer | header name | query
result_url_json_pointer=""
status_json_pointer=""
status_success_value="succeeded"
status_failure_value="failed"
```

Formats: GLB (preferred), glTF, OBJ, FBX when the importer is available. Unsupported artifacts are rejected with an explanation; no file is imported.

---

## 2. Settings storage

### Files

| File | Contents | Permissions |
|---|---|---|
| `user://ritya_ai/settings.cfg` | provider, endpoint, model, temperature, limits, UI prefs | user read/write |
| `user://ritya_ai/secrets.cfg` | API keys only | `0600` on Unix; app-private on Android |

On Android, `user://` maps to the application's private sandbox; other apps cannot read it. On desktop, Ritya writes secrets with owner-only permissions and warns if the filesystem cannot enforce them.

### Schema

```ini
[provider]
id="openai_compatible"
base_url="https://api.openai.com/v1"
model="gpt-4.1-mini"
temperature=0.2
max_tokens=4096
timeout_seconds=60
stream=false

[privacy]
send_project_context=false
redact_paths=true

[usage]
prompt_tokens=0
completion_tokens=0
total_tokens=0
requests=0
```

```ini
[secrets]
api_key="..."
"3d.api_key"="..."
```

### Environment overrides (CI and power users)

| Variable | Purpose |
|---|---|
| `RITYA_AI_PROVIDER` | provider id |
| `RITYA_AI_BASE_URL` | endpoint |
| `RITYA_AI_MODEL` | model id |
| `RITYA_AI_API_KEY` | chat key (never logged) |
| `RITYA_AI_3D_API_KEY` | 3D provider key |
| `RITYA_AI_TIMEOUT` | request timeout seconds |

Environment values take precedence over the settings UI for that session. The UI shows a badge when an override is active.

### Future: OS keyring

A keyring integration (libsecret on Linux, Keychain on macOS, Credential Manager on Windows) is planned but not assumed. Until then, the documented guarantee is app-private storage with restricted permissions, plus environment overrides for users who do not want keys on disk.

---

## 3. Request contract

### Chat

```
POST {base_url}/chat/completions
Authorization: Bearer {api_key}
Content-Type: application/json

{
  "model": "...",
  "messages": [{"role": "system|user|assistant", "content": "..."}],
  "temperature": 0.2,
  "max_tokens": 4096,
  "stream": false,
  "response_format": {"type": "json_object"}   // only when a feature needs JSON
}
```

Response handling:

- success: `choices[0].message.content`, optional tool calls
- usage: `usage.prompt_tokens`, `usage.completion_tokens`, `usage.total_tokens`
- errors: HTTP status + provider error message, redacted; actionable hints for 401/403/404/429/timeout
- malformed/truncated JSON: explicit parse error, no partial apply

### Model discovery

`GET {base_url}/models` where supported; otherwise a manual model field remains available. Model lists are cached per provider/base URL for the session only.

### Connection test

1. Validate URL scheme (`https`, or `http` for localhost/private LAN with warning).
2. `GET /models` with a short timeout (5 s).
3. If unsupported, send a minimal chat request (`max_tokens=1`) only after the user clicks **Test**.
4. Report latency, HTTP status, model count, and a redacted error.

No project content is included in connection tests.

---

## 4. Streaming

Phase 3 ships non-streaming requests. Streaming (SSE) is added behind the same provider interface:

- parse `data:` frames incrementally,
- handle `[DONE]`,
- cancel by closing the connection,
- fall back to non-streaming on malformed streams,
- never render partial tool/JSON payloads as final results.

---

## 5. 3D generation flow

```
prompt + options
   → validate provider configured
   → POST submit            (returns job id)
   → poll every N seconds   (bounded retries, cancel supported)
   → download artifact      (size limit, checksum if provided)
   → validate format        (magic bytes + importer)
   → import into temp dir
   → preview in SubViewport
   → user saves → copy under res://<project>/ritya_assets/<slug>/
```

Failure behavior is explicit:

- no provider configured → action disabled with "Configure a 3D provider in Ritya AI → Settings"
- provider error → show code/message, no fake model
- timeout → cancel job, keep prompt for retry
- corrupted download → delete partial file, report validation failure

No placeholder or sample model is ever presented as generated output.

---

## 6. Privacy rules

- Project files are sent only when the user enables context and confirms the visible summary.
- Secrets are excluded from prompts, logs, diffs, crash reports, and error dialogs.
- URLs are normalized and displayed before the first request.
- Redirects to a different host require confirmation (prevents key leakage).
- TLS certificates are validated by default. Self-signed endpoints require an explicit per-provider opt-in with a persistent warning.

---

## 7. Adding an adapter

1. Implement `RityaAIProvider` (or `Ritya3DProvider`) in `modules/ritya_ai/addon/core/providers/`.
2. Declare capabilities: chat, models, streaming, JSON mode, 3D jobs.
3. Add request/response mapping; never embed keys.
4. Add mock-server tests for success and representative failures.
5. Register the adapter and add a settings preset.
6. Document it here, including verification date and tested API version.

Adapters must degrade gracefully: unknown fields ignored, missing usage tolerated, non-JSON errors surfaced as text (truncated and redacted).
