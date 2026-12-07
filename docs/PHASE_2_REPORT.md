# Phase 2 Report — Module, UI Shell, Branding

Status: implementation complete; engine compile + smoke test pending CI.
Base: Godot `4.7.2-stable` (`ed1daf0f`), branch `ritya-ai-studio`.

---

## 1. What was built

### Native module

`modules/ritya_ai/` is a self-contained engine module:

- `register_types.cpp` registers a native `EditorPlugin` at editor initialization using `EditorPlugins::add_by_type<RityaAIPlugin>()` (the same public mechanism used by the CSG module).
- `RityaAIPlugin` extracts the embedded bundle to `user://ritya_ai/bundle/<content-hash>/` and loads `bootstrap.gd` from that cache.
- The GDScript bootstrap builds the dock UI and returns a `Control`; the plugin attaches it to a global `EditorDock` in the lower-right slot.
- Failure paths create a visible fallback dock with a diagnostic instead of crashing or silently disappearing.
- Template builds compile the module as a no-op; no editor code is included.

### Bundle embedding

`SCsub` invokes `ritya_builders.py` at configure time. It:

1. Walks `addon/` (skips `.uid`, imports, tests),
2. Computes a SHA-256 content hash,
3. Emits `editor/ritya_ai_bundle.gen.h` with byte arrays and paths,
4. Rewrites only when content changes (deterministic builds).

This makes the editor a single binary on all platforms, including Android, with no external addon installation step.

### UI

A five-tab dock implemented entirely in GDScript:

| Tab | Contents |
|---|---|
| Assistant | Provider status, prompt editor, Generate with AI (disabled), Explain/Fix/Optimize, output preview, privacy note |
| 3D Studio | Category and prompt, format chips, preview area, save/import card |
| World | World brief, seed/budget, layer toggles, plan summary, preview |
| Game | Template selector, description, prototype feature list, preview/create |
| Settings | Provider/endpoint/key/model/temperature form, connection test, token usage, storage/privacy |

All AI actions are intentionally disabled and labeled with the phase that enables them. The UI does not pretend to be functional.

Design: dark cards, teal accent, container-based responsive layout, minimum width 340 px. Shared styles live in `ui/ui_kit.gd`; no `.tscn` or external font assets.

### Branding

- `version.py` product name: `Ritya AI Godot Studio` (short name remains `godot`; version numbers unchanged).
- New `main/splash_editor.png`, generated reproducibly by `modules/ritya_ai/branding/generate_splash.py`.
- New `Ritya Dark` editor theme preset (deep slate + teal accent), default for fresh settings; all stock presets remain.
- About dialog retains Godot copyright lines and adds the Ritya copyright + unofficial-fork disclaimer.
- Upstream license and notices untouched.

---

## 2. Tests performed locally

Environment: stock Godot `4.7.2-stable` ARM64 binary (official build), headless.

```
RITYA_AI_TESTS: 22 checks passed
```

Coverage:

- every `.gd` file parses (including `reload()` verification),
- bootstrap loads and instantiates from a cached path,
- dock returns a `Control` and builds headlessly,
- exactly five tabs with correct titles,
- "Generate with AI" exists and is disabled,
- "Test connection" exists and is disabled,
- minimum dock width ≤ 420 px (actual: 340 px).

The C++ module cannot be compiled on the current device (no Clang/NDK). CI is the verification path.

---

## 3. CI

| Workflow | Purpose |
|---|---|
| `ritya-gdscript.yml` | Downloads official Godot 4.7.2 and runs the 22 headless checks |
| `ritya-linux.yml` | Builds the Linux editor with the module, runs headless editor smoke test, asserts `RITYA_AI: dock ready` |

Smoke test also fails on `SCRIPT ERROR`, bundle load failures, or plugin fallback messages.

---

## 4. Known limitations

- Native plugin + embedded bundle is validated only after the CI Linux build succeeds.
- The dock has no screenshots yet from a running native editor; the GDScript layout is tested headlessly.
- Android build is Phase 9; this phase does not produce an APK.
- No provider settings persist yet; fields are disabled placeholders.
- Editor splash is 1024×576; very small windows may clip it (Godot disables splash stretching).

---

## 5. Next phase

Phase 3 implements:

- settings + secret storage,
- provider adapters and connection tests,
- a mock HTTP test server,
- enabling the Settings and Assistant controls with real requests,
- token accounting and redaction.
