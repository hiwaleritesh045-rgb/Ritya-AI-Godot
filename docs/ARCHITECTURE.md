# Architecture — Ritya AI Godot Studio

Baseline: Godot 4.7.2 (`ed1daf0f`). This document describes both the upstream engine structure we must preserve and the design used to add Ritya AI.

---

## 1. Upstream engine map

| Directory | Responsibility |
|---|---|
| `core/` | Object model, Variant, math, containers, IO, OS abstraction, threading, templates |
| `scene/` | Scene tree, Node types, resources, 2D/3D nodes, GUI, animation, audio |
| `servers/` | RenderingServer, PhysicsServer, AudioServer, NavigationServer, TextServer, XR |
| `drivers/` | Backends: Vulkan, OpenGL, ALSA/PulseAudio, WASAPI, display servers |
| `modules/` | Optional/compiled features: GDScript, Mono, glTF, FBX, Jolt, SVG, WebSocket, mbedTLS |
| `editor/` | EditorNode, docks, inspector, scene editors, script editor, import/export, project manager, themes |
| `platform/` | OS and platform integrations (`linuxbsd`, `android`, `windows`, `macos`, `web`, `ios`) |
| `main/` | Entry point, engine setup, main loop, splash, performance monitors |
| `tests/` | doctest-based unit/integration tests |
| `thirdparty/` | Vendored dependencies (zlib, libpng, freetype, etc.) |
| `.github/workflows/` | Official CI: Linux/Android/Web/Windows/macOS builds, static checks |

Important editor entry points:

- `editor/editor_node.cpp` — editor singleton, window title, plugin registration. Native plugins are created at startup from `EditorPlugins::create(i)`.
- `editor/plugins/editor_plugin.{h,cpp}` — `EditorPlugin` base class and `EditorPlugins::add_by_type<T>()` registry.
- `editor/docks/` — built-in docks (inspector, filesystem, scene tree, history, import).
- `editor/gui/code_editor.cpp`, `editor/script/` — script editing stack.
- `main/main.cpp` — boot, project manager/editor detection, splash (`main/splash*.gen.h`), startup.
- `platform/android/java/` — Gradle projects for editor and export templates; package `org.godotengine.editor.v4`.
- `version.py` — product name/version used in window titles and About.

GDScript editor plugins normally load from `res://addons/<name>/plugin.cfg` per project. Ritya must be available **without per-project installation** and **inside the Android editor**, so it cannot rely on the project addons folder.

---

## 2. Integration strategy: isolated module + native plugin bootstrap

Ritya ships as an engine module:

```
modules/ritya_ai/
  config.py                 SCons module config (enabled, no deps)
  SCsub                     builds C++ and embeds addon files
  register_types.cpp        registers the editor plugin at MODULE_INITIALIZATION_LEVEL_EDITOR
  editor/
    ritya_ai_plugin.{h,cpp} native EditorPlugin; owns dock and lifecycle
    ritya_ai_bundle.{h,cpp} embedded file extraction/versioning
  addon/                    GDScript implementation (UI, providers, features)
    plugin.gd               bootstrap object (not an EditorPlugin itself)
    core/...                settings, providers, API client, context, approvals
    ui/...                  docks, tabs, chat, diff viewer, studio panels
    features/...            codegen, 3d studio, world builder, game creator, npc
    assets/...              icons, theme resources
  addon_tests/              headless GDScript test project (runs with stock Godot)
```

### Startup sequence

1. Godot registers editor module initialization (`MODULE_INITIALIZATION_LEVEL_EDITOR`).
2. `register_types.cpp` calls `EditorPlugins::add_by_type<RityaAIPlugin>()` (same pattern as `modules/csg`).
3. `EditorNode` instantiates all registered native plugins during startup.
4. `RityaAIPlugin::_enter_tree()`:
   - reads the build-time embedded addon manifest (version hash);
   - extracts missing/changed files into `user://ritya_ai/bundle/<hash>/`;
   - loads `bootstrap.gd` from that cache via `ResourceLoader`;
   - lets the GDScript bootstrap build the dock `Control` and returns it;
   - adds it with `add_control_to_dock(DOCK_SLOT_RIGHT_BL, control)`, registers icons and menu items.
5. GDScript feature services call back into the native plugin only for editor integration (docks, main screen, undo, file system notifications). All AI logic remains in GDScript.

Why this design:

- **No invasive editor patch**: registration uses the public plugin registry; no modifications to `editor_node.cpp` are required for the AI workspace.
- **Rebase-friendly**: Ritya code is confined to `modules/ritya_ai/`; branding patches are enumerated in `docs/MODIFICATIONS.md`.
- **Works in exported editor builds**, including Android, because the addon travels inside the binary as embedded data.
- **Testable locally**: the same `addon/` directory runs as a regular editor addon in a throwaway project using an official Godot 4.7.2 binary, without compiling the engine.
- **No new third-party runtime dependency**: HTTP via engine `HTTPRequest`/`HTTPClient`, JSON via `JSON`, crypto via `mbedtls` module if needed.

### Embedding and cache extraction

`SCsub` runs a small Python builder that walks `addon/`, excludes test/import junk, and generates:

```cpp
// ritya_ai_bundle.gen.h
struct RityaBundleFile { const char *path; const char *data; int size; };
static const RityaBundleFile ritya_bundle_files[] = { ... };
static const char *ritya_bundle_hash = "...";
```

At runtime, files are written under `user://ritya_ai/bundle/<hash>/`. Extraction is atomic per version (write to temp dir, then rename). The GDScript bootstrap is loaded from the cache with `load()` and all intra-bundle references are resolved relative to `bootstrap.gd`'s directory. Cache invalidation uses the build hash, so editor upgrades refresh the bundle.

Fallback path (if user:// script loading is unavailable on a platform): the native plugin can host the dock and instantiate feature objects only, or the build can pre-pack the addon into a PCK mounted at startup. This decision is validated in Phase 2 before feature work.

---

## 3. UI composition

The Ritya dock is a `TabContainer` hosted in a right-bottom dock:

| Tab | Contents |
|---|---|
| Assistant | Chat transcript, context chips (active script/scene/files), prompt box, model badge, token meter, stop button |
| 3D Studio | Prompt, category, provider/model, job timeline, preview viewport, import/save |
| World Builder | Prompt, plan summary, seed, budget, preview viewport, generate/apply |
| Game Creator | Description, template, feature toggles, plan, preview/apply |
| Settings | Provider card, endpoint/key/model/temperature, test connection, usage, privacy |

Additional integration:

- A `Ritya AI` button on the editor's main screen toolbar opens/focuses the dock.
- Script editor context menu entries ("Explain with AI", "Fix with AI", "Optimize with AI").
- Status bar indicator for provider state (configured/unconfigured/error).

All controls use theme variation names from the Ritya theme preset; no hardcoded font sizes or colors. Layout uses containers and `EditorScale`-aware metrics so Android and HiDPI desktops behave.

---

## 4. AI provider architecture

```
Assistant / Features
        │
        ▼
 RityaAIClient (retry, timeout, usage, redaction)
        │
        ▼
 RityaAIProvider (interface)
   ├── OpenAICompatibleProvider  (OpenAI, OpenRouter, local servers, custom)
   ├── OpenRouterProvider        (headers, model catalog)
   ├── LocalProvider             (Ollama/LM Studio defaults)
   └── Ritya3DProvider           (job-based text-to-3D)
```

### Chat provider interface

```gdscript
class_name RityaAIProvider
extends RefCounted

func get_id() -> String
func get_display_name() -> String
func validate_config() -> Array[String]          # human-readable problems
func list_models() -> RityaAIResult
func chat(request: RityaChatRequest) -> RityaAIResult
func test_connection() -> RityaAIResult
```

`RityaChatRequest` carries messages, model, temperature, max tokens, optional JSON schema, and stop sequences. `RityaAIResult` carries success, text, tool/function payload, usage, HTTP status, provider error code, and redacted diagnostics.

OpenAI-compatible request shape (`POST {base_url}/chat/completions`) covers OpenAI, OpenRouter, Ollama (`/v1`), LM Studio, llama.cpp server, vLLM, and most gateways. Provider-specific headers (e.g., OpenRouter attribution) are adapter options, not forks of the client.

Streaming (SSE) is a Phase 3 stretch item; non-streaming requests ship first for reliability. The UI remains responsive by running requests on a worker thread with cancellation.

### 3D provider interface

Text-to-3D services are asynchronous:

```gdscript
class_name Ritya3DProvider
func submit(prompt, options) -> RityaJob
func poll(job) -> RityaJob
func download(job, destination_dir) -> RityaAssetResult
```

Adapters map their REST dialect to this interface through configuration (submit path, poll path, result JSON pointers, auth header). Supported artifact formats: GLB, glTF, OBJ, FBX when importer support exists. Validation checks magic bytes/extension, size limits, and successful import before the asset is accepted.

---

## 5. Approval and apply pipeline

Every mutating AI action follows the same pipeline:

```
prompt/context → provider → structured proposal
      → validation (schema, parse, size, path safety)
      → preview (diff / scene preview / asset preview)
      → explicit user approval
      → apply (undo-aware)
      → verification (parser, import, scene load)
      → result report + rollback option
```

- **Code**: path allowlist within the project, no writes outside `res://`, no overwriting binary resources, diff view before write, backup content retained for undo.
- **Scenes**: proposals are declarative node lists; applied through `EditorUndoRedoManager` actions so one undo removes the whole generated subtree.
- **Worlds/games**: generated into a new scene or a new project directory; existing files are never silently replaced.
- **Assets**: copied to a project subfolder, imported, then instanced; partial downloads are deleted on failure.

No generated GDScript is executed automatically during generation. World/game preview runs only after the user requests preview, and the applied project can always be reverted by deleting generated files (listed in a manifest).

---

## 6. Project context and privacy

The assistant can use:

- explicitly attached files,
- a compact project tree summary,
- active scene path and selected node type,
- current script text and cursor context,
- engine version and enabled modules.

Sending context requires an explicit "Include project context" toggle and a visible summary of exactly what will be sent. Context is truncated deterministically (token budget) with a note in the prompt. Nothing is uploaded on editor startup, connection test, or model listing.

---

## 7. Runtime NPC components

NPC features need runtime support in generated games, not only editor UI. The addon includes a runtime template (`addon/runtime/`) copied into projects when NPC features are selected:

- `RityaNPC` (CharacterBody3D/2D): personality, state machine, navigation agent.
- `RityaDialogue`: offline rule/tree fallback + optional HTTP provider call with timeout.
- `RityaDialogueUI`: minimal themed dialogue box.

These scripts have no editor dependency and run in exported games. AI dialogue is opt-in per NPC; offline mode is the default.

---

## 8. Build system

- Module compiled with the engine via SCons. `config.py` declares zero required external libraries.
- Editor-only code guarded by `TOOLS_ENABLED`; runtime NPC scripts are data (GDScript), not C++.
- CI:
  - Linux editor build for fast compile validation and headless tests.
  - Android arm64 editor build + Gradle APK for device artifacts.
  - GDScript bundle tests with a stock Godot 4.7.2 binary (fast, independent of engine compile).
- Version metadata: `0.x.y+godot4.7.2`, surfaced in About and release tags.

---

## 9. Testing layers

| Layer | Tool | Scope |
|---|---|---|
| GDScript unit | custom headless runner (`--headless --script`) | provider serialization, parsing, diff, settings, redaction, world plan |
| Engine unit | doctest (`tests=yes`) | C++ bundle extraction, path safety |
| Integration | headless editor script | dock loads, files extract, generated project parses and runs N frames |
| Provider mock | local Python HTTP server | success/401/timeout/stream truncation/job polling |
| Device | Android ARM64 | install, launch, edit, save, export |
| CI | GitHub Actions | builds, tests, APK, checksums |

---

## 10. Known constraints

- Godot 4.7.2's Android editor requires SDK 36, NDK 29.0.14206865, JDK 17, and ARM64 native libs; compilation is done in CI.
- The development phone cannot compile the engine; all C++ validation is CI-based.
- Text-to-3D and LLM features require user-supplied provider credentials; the repository ships no keys and no bundled models.
- GDScript has no process sandbox; therefore AI output is never executed before explicit approval, and world/game generation is constrained to declarative data plus vetted templates.
