# Security and Privacy

Ritya AI adds networked AI features to a local game engine. This document defines the security guarantees we implement and the threats we explicitly consider.

---

## 1. Credentials

- API keys are **never** hardcoded, committed, printed, or included in prompts.
- Keys are stored in `user://ritya_ai/secrets.cfg`, written with owner-only permissions (`0600`) on Unix. Android storage is inside the app sandbox.
- The settings UI masks keys after entry and provides a delete action.
- Error reports, logs, and connection-test output redact `Authorization` headers and key-shaped strings.
- CI uses repository secrets only; logs are reviewed for accidental echo. Secret scanning runs before release.
- Environment overrides (`RITYA_AI_API_KEY`) are supported for users who prefer not to persist keys.

**Known limitation:** Godot has no cross-platform OS keyring API in this baseline. Keyring integration is planned; until then, a user with root access to the device can read the settings file, as with most desktop applications.

---

## 2. Project data

- Nothing is uploaded on startup, model listing, or connection test.
- The assistant sends project context only when **Include project context** is enabled, and the UI lists exactly which files/fields are included.
- Attached files are user-selected; paths are shown before the request.
- Binary assets, secrets files, `.git`, and import caches are excluded by default.
- World/Game/3D features send only the user prompt and non-sensitive options, never the full project.

---

## 3. Generated content

AI output is untrusted input.

- Code is shown as a diff and written only after approval.
- Writes are restricted to the open project (`res://`), with path-traversal and symlink checks.
- Existing files require explicit overwrite confirmation; prior content is retained for undo.
- Generated scripts are parsed before being reported as applied. They are never auto-executed.
- Scene generation uses declarative data and vetted builder templates; arbitrary GDScript from a model is not evaluated during preview.
- Asset downloads are size-limited, extension/magic-byte validated, and deleted on failure.
- Prompt injection from project files or model output cannot trigger file writes or network calls without UI approval.

---

## 4. Network

- HTTPS is required for remote providers by default.
- Redirects to a different host are blocked for authenticated requests unless the user explicitly allows them.
- TLS certificate validation is on; self-signed endpoints require an explicit per-provider opt-in with a persistent warning.
- HTTP is allowed for `localhost`/private LAN endpoints, with a visible "unencrypted" badge.
- Requests have bounded timeouts, retries, and response-size limits.
- Provider responses are parsed defensively; malformed JSON cannot crash the editor.

**Android note:** local HTTP endpoints require cleartext support in the editor manifest. Ritya restricts cleartext to user-configured local endpoints and displays a warning; remote endpoints must use HTTPS.

---

## 5. Android permissions

The editor APK requires `INTERNET` for AI providers. Existing Godot editor permissions for project/storage access remain unchanged. Ritya does not add contacts, location, camera, microphone, or background-service permissions.

---

## 6. Threat model summary

| Threat | Mitigation |
|---|---|
| Key theft from repo or logs | No keys in repo; 0600 storage; redaction tests |
| Key exfiltration via redirect | Host pinning on authenticated requests |
| Malicious/compromised provider response | Schema validation, size limits, no auto-execution |
| Prompt injection in project files | Context is data, never instructions; writes require approval |
| Path traversal in generated paths | Canonicalization under `res://`, reject `..` and absolute paths |
| Zip-bomb/oversized 3D asset | Download size cap, import timeout, cleanup |
| Supply-chain dependency | No new runtime dependency; vendored engine libs only |
| Secret leakage in release | Secret scanning + manual review before tagging |

---

## 7. Reporting

Open a private security advisory on the repository or contact the maintainer through GitHub. Do not include real API keys or private project files in reports. Include engine version, provider, steps, and redacted logs.

---

## 8. Release checklist (security)

- [ ] `git grep` for key patterns and provider tokens
- [ ] secret scan over full history
- [ ] no `settings.cfg`/`secrets.cfg` in tree
- [ ] logs contain no Authorization headers
- [ ] APK signed; checksum published
- [ ] release notes state unsigned/debug status explicitly when applicable
