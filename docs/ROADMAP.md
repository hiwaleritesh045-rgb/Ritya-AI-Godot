# Ritya AI Godot Studio — Development Roadmap

Baseline: Godot `4.7.2-stable` (`ed1daf0f`), fork `hiwaleritesh045-rgb/Ritya-AI-Godot`, branch `ritya-ai-studio`.

**Guiding rules**

1. Upstream behavior is preserved unless a change is explicitly documented.
2. Ritya code is isolated in `modules/ritya_ai/`; core patches stay minimal.
3. Every AI action that changes a project is previewed and requires approval.
4. No provider response is faked. Unconfigured or failed APIs surface a clear error.
5. A phase is "done" only when its automated checks pass and its manual test script has been executed.

---

## Phase 1 — Clone, audit, architecture ✅

**Deliverables**

- Fork of official Godot at `4.7.2-stable`, branch `ritya-ai-studio`.
- Environment audit (hardware, toolchain, SDK/NDK, storage).
- Engine architecture map and integration design.
- Roadmap, build, provider, security, and modification docs.
- License and attribution preserved.

**Verification**

- `git log` shows upstream commit as base; upstream license files untouched.
- All documented build prerequisites match Godot 4.7.2 (SDK 36, NDK 29.0.14206865, JDK 17, SCons 4.10.1).
- Docs reviewed against source paths that exist in the tree.

---

## Phase 2 — Ritya branding and editor UI shell

**Goal:** A branded, coherent editor experience that builds and launches, with the AI workspace present (UI shell; providers not yet wired).

**Work items**

1. `modules/ritya_ai/` module skeleton:
   - `config.py`, `SCsub`, `register_types.cpp`
   - Native `EditorPlugin` registered with `EditorPlugins::add_by_type<RityaAIPlugin>()`
   - Build-time embedding of `modules/ritya_ai/addon/**` and extraction to `user://ritya_ai/<version>/` at editor startup
   - GDScript bootstrap loaded from the extracted cache, dock added via native plugin
2. Ritya dock with tabs: **Assistant**, **3D Studio**, **World Builder**, **Game Creator**, **Settings** (placeholder views with final layout).
3. Dark professional theme:
   - Ritya color preset (deep slate base, teal/indigo accent) while keeping Godot theme presets available.
   - Custom toolbar/menu entry: `Ritya AI` main-screen button and dock toggle.
4. Branding:
   - Window title: `Ritya AI Godot Studio` + upstream version string.
   - Editor splash (`main/splash_editor.png`), project manager branding, About dialog attribution block.
   - `version.py` product name update, preserving `docs` and Godot copyright strings.
5. Responsive layout checks at desktop and Android editor sizes.

**Acceptance tests**

- Linux editor build compiles via CI (`scons platform=linuxbsd target=editor`).
- Editor launches headless with module enabled (`--headless --editor --quit`).
- Dock exists, all five tabs render, toggling works, no engine errors.
- Theme switch back to stock presets still works.
- Screenshot evidence for desktop and 1280×720 (tablet-class) layout.

---

## Phase 3 — AI provider and settings system

**Goal:** Real, testable provider connectivity with secure configuration.

**Work items**

- `RityaAIProvider` abstraction in GDScript:
  - `chat(request)`, `stream_chat(request)` (SSE), `list_models()`, `test_connection()`
  - adapter registry: OpenAI-compatible, OpenRouter, local (Ollama/LM Studio/llama.cpp), custom
- Settings UI:
  - provider, base URL, API key, model, temperature, max tokens, timeout
  - connection test with latency and error details
  - token usage counters (prompt/completion/total), reset
- Storage:
  - `user://ritya_ai/settings.cfg`, `chmod 600` on Unix
  - environment overrides (`RITYA_AI_API_KEY`, `RITYA_AI_BASE_URL`, `RITYA_AI_MODEL`)
  - key redaction in logs, error dialogs, and crash reports
- Never send project data from this phase.

**Acceptance tests**

- Unit tests for request serialization, URL normalization, redaction.
- Live connection test against a mock local HTTP server; success, 401, timeout, malformed response.
- Optional live test with a user-supplied key (manual).
- Restart persists settings; keys never appear in `git status` or logs.

---

## Phase 4 — AI coding assistant and editor actions

**Goal:** Generate, explain, review, and safely apply code inside the editor.

**Work items**

- Chat panel with project context controls:
  - selected files only, explicit consent, size limits
  - project tree summary, active scene, selected node, current script
- Actions: generate GDScript, generate C++, explain code, find bugs, fix, optimize, generate from prompt.
- **Generate with AI** workflow:
  1. prompt + context
  2. model response parsed into file proposals
  3. diff preview in a read-only editor
  4. approve/reject; approved writes use `EditorFileSystem` + undo metadata
  5. run parse check; report errors; allow rollback
- Script editor integration: context-menu entries and an AI side panel aware of the active script.
- Error detection: GDScript parser output mapped to lines; optional AI explanation of engine errors.

**Acceptance tests**

- Golden-file tests for response parsing and diff generation.
- Invalid code, truncated responses, and non-code replies are rejected safely.
- Applying a proposal creates a file, registers it, and undo/revert restores prior content.
- No writes occur without approval (test via instrumentation).
- Generated GDScript parses in headless Godot.

---

## Phase 5 — AI 3D Model Studio

**Goal:** Real text-to-3D through user-configured external providers, with honest failure states.

**Work items**

- Provider adapter protocol: submit job → poll status → download artifact → validate format.
- Configurable adapters for services exposing REST job APIs (Meshy, Tripo, custom); no provider-specific keys hardcoded.
- Studio UI: prompt, category presets (character/building/vehicle/prop/environment), provider/model, job progress, logs.
- Preview: import into a temporary scene, orbit camera, bounding-box stats.
- Save: copy GLB/glTF/OBJ into project, run Godot import, create scene, optional collider.
- FBX: expose only when the importer is available; explain external converter requirements.
- Explicit unavailable state when no provider is configured; no placeholder models presented as AI output.

**Acceptance tests**

- Mock provider server covering success, failure, timeout, corrupted download, unsupported format.
- Imported GLB appears in the project and can be instanced in a scene.
- Cancellation stops polling and leaves no partial assets.
- API unavailable → UI states "provider not configured", action disabled.

---

## Phase 6 — AI World Builder

**Goal:** Natural language → deterministic, editable Godot scene.

**Work items**

- Planner schema (JSON): terrain params, roads, buildings, props, vegetation, lighting, spawn, budget limits.
- Deterministic generator using engine primitives (ArrayMesh terrain, MultiMesh vegetation/props, CSG or mesh buildings), seeded RNG.
- Preview in an isolated `SubViewport`/scene; regenerate with seed; stats (node count, triangles).
- Apply: create scene under `res://`, register with `EditorFileSystem`, open in 3D editor.
- LLM is optional: a local rule-based parser handles common descriptions; AI refines the plan when configured.
- Safety: cap generated nodes/triangles, validate schema, no arbitrary script execution.

**Acceptance tests**

- Same prompt + seed → identical scene hash.
- Node/triangle budgets enforced.
- Generated scene loads, has player spawn and lighting, and runs at interactive framerate on CI smoke test.
- Malformed LLM plan falls back or errors without partial writes.

---

## Phase 7 — Create Game with AI + NPC system

**Goal:** Playable prototype from a description, plus AI-assisted NPCs.

**Work items**

- Project scaffolder: `project.godot`, folders, main scene, input map, rendering defaults.
- Templates: 3D third-person, 3D first-person, 2D top-down.
- Generated pieces: player controller, camera rig, collision, UI/HUD, lighting, spawn, win/lose stub.
- **Preview** runs the prototype in-editor; **Apply** writes files only after approval.
- NPC tools: behavior presets (idle/wander/patrol/follow/talk), navigation setup, dialogue trees.
- Dialogue: LLM-generated lines with personality/system prompt; offline deterministic fallback; rate/timeout handling.
- Runtime NPC components included in generated projects; no cloud dependency required for offline mode.

**Acceptance tests**

- Each template generates a project that launches headlessly and passes a smoke test (scene loads, player script parses, input actions exist).
- Third-person prototype runs for N frames in CI with no script errors.
- Dialogue offline fallback returns valid responses with provider disabled.
- NPC navigation path exists on a test navmesh.

---

## Phase 8 — Android ARM64 compatibility

**Goal:** Prove the editor runs on ARM64 Android with the Ritya module.

**Work items**

- Local environment check (already done): no local NDK, so CI is primary.
- Android native build: `scons platform=android target=editor arch=arm64`.
- Gradle editor APK with application ID `com.ritya.aistudio`, label, icons, splash.
- Device test matrix (at minimum one ARM64 Android 12+ device):
  - install, launch, grant storage, open/create project
  - 2D/3D viewport, inspector, script editor
  - Ritya dock renders; settings persist; no crash on rotation/background
- Fix Android-specific UI scaling and file access issues.

**Acceptance tests**

- APK installs and launches on the target device.
- Smoke script: create project, add node, open script, open Ritya dock, save, export sample.
- Logcat free of fatal errors in the flow.

---

## Phase 9 — APK build automation

**Goal:** Reproducible signed release builds.

**Work items**

- GitHub Actions workflow:
  - Ubuntu 24.04 runner, JDK 17, SCons, Android SDK 36/build-tools 36.1, NDK 29.0.14206865
  - build editor native libs (arm64), `./gradlew generateGodotEditor`
  - upload unsigned APK as workflow artifact for every successful build
- Signing via repository secrets (`ANDROID_KEYSTORE_BASE64`, alias, passwords); never commit keystores.
- Optional debug-signed release for testers, clearly labeled.
- Versioning scheme: `0.x.y+godot4.7.2`.

**Acceptance tests**

- Workflow produces an APK artifact from a clean checkout.
- APK signature verified (`apksigner verify`).
- Release job only runs when build + signature checks pass.

---

## Phase 10 — Repository publication and release

**Goal:** Public, documented, verifiable release.

**Work items**

- Push source with logical commit history and modification log.
- README, build/install, provider setup, security, license.
- Tag `v0.1.0-ritya` only after a green build.
- GitHub Release with APK + SHA-256 checksum + release notes.
- Actions artifact retention and changelog automation.

**Acceptance tests**

- Fresh clone builds in CI.
- APK downloads from Release, checksum matches, installs.
- No secrets in git history (`gitleaks` or equivalent).
- Upstream MIT notices present in binary About dialog and repo.

---

## Risk register

| Risk | Impact | Mitigation |
|---|---|---|
| Mobile-only dev environment cannot compile Godot | High | CI-first builds; local GDScript-only testing |
| Android build time/runner limits | Medium | Native libs cache, arm64-only editor, split workflows |
| LLM output invalid or unsafe | High | Schema validation, preview/approval, no auto-execution, undo |
| Provider API drift | Medium | Adapter layer, configurable endpoints, mock tests |
| Large fork diverges from upstream | Medium | Minimal core patches, isolated module, rebase guide |
| API key leakage | High | 0600 storage, env overrides, redaction tests, secret scanning |
| Text-to-3D providers require paid keys | Medium | Honest unconfigured state, custom adapter, no fake assets |
| Trademark/name concerns | Low | Explicit unofficial-fork disclaimer, upstream attribution |

---

## Definition of done for v0.1

- Editor builds for Linux (CI) and Android ARM64 (CI APK).
- Branded UI and AI dock.
- At least one working chat provider (OpenAI-compatible/local) with settings and connection test.
- Code generation → diff → approval → apply flow verified.
- World Builder produces a deterministic playable scene.
- Game Creator produces a runnable 3D third-person prototype.
- 3D Studio imports a real provider-generated GLB (when configured).
- Docs, license, security notes, modification log complete.
- Release APK signed and published with checksum.
