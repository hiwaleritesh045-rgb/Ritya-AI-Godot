# Modification Log

All changes relative to upstream Godot `4.7.2-stable` (`ed1daf0f`) are recorded here. The goal is a minimal, auditable diff that can be rebased onto future stable releases.

Legend: **A** added, **M** modified, **D** deleted (none permitted without explicit review).

---

## Phase 1 — Audit and documentation

| Path | Type | Change |
|---|---|---|
| `README.md` | M | Ritya project overview, status, build/provider pointers |
| `NOTICE.md` | A | Upstream attribution and Ritya licensing |
| `docs/ROADMAP.md` | A | Staged implementation plan and acceptance tests |
| `docs/ARCHITECTURE.md` | A | Engine map and Ritya integration design |
| `docs/BUILDING.md` | A | Linux/Android/GDScript build instructions |
| `docs/AI_PROVIDERS.md` | A | Provider contract and privacy rules |
| `docs/SECURITY.md` | A | Threat model and credential handling |
| `docs/MODIFICATIONS.md` | A | This file |
| `docs/PHASE_1_REPORT.md` | A | Environment audit and inspection findings |

No engine source files were modified in Phase 1. `LICENSE.txt`, `COPYRIGHT.txt`, and `AUTHORS.md` are untouched.

---

## Phase 2 — Module, dock UI, branding

| Path | Type | Change |
|---|---|---|
| `modules/ritya_ai/config.py` | A | Module config; no external dependencies |
| `modules/ritya_ai/SCsub` | A | Builds native plugin and embeds `addon/` at configure time |
| `modules/ritya_ai/ritya_builders.py` | A | Generates `ritya_ai_bundle.gen.h` from the GDScript bundle |
| `modules/ritya_ai/register_types.{h,cpp}` | A | Registers `RityaAIPlugin` at editor module init |
| `modules/ritya_ai/editor/ritya_ai_plugin.{h,cpp}` | A | Extracts bundle, loads bootstrap, owns the dock |
| `modules/ritya_ai/addon/**` | A | GDScript UI shell (dock, five tabs, theme kit, bootstrap) |
| `modules/ritya_ai/addon_tests/**` | A | Headless test project and runner |
| `modules/ritya_ai/branding/generate_splash.py` | A | Reproducible splash generator |
| `main/splash_editor.png` | A | Ritya editor splash (upstream tag has none) |
| `version.py` | M | Product name is now "Ritya AI Godot Studio"; short name and version unchanged |
| `editor/themes/editor_theme_manager.cpp` | M | Adds "Ritya Dark" color preset |
| `editor/settings/editor_settings.cpp` | M | Adds preset to the enum and makes it the default for fresh settings |
| `editor/gui/editor_about.cpp` | M | Adds Ritya copyright/unofficial-fork notice below Godot credits |
| `.github/workflows/ritya-gdscript.yml` | A | Headless GDScript UI tests |
| `.github/workflows/ritya-linux.yml` | A | Linux editor build + native plugin smoke test |
| `.github/workflows/runner.yml` | M | Upstream aggregator runs static checks and the Android ARM64 editor build only |
| `.github/workflows/android_builds.yml` | M | Android matrix restricted to the ARM64 editor; caches the debug keystore for stable APK signatures; publishes the `android-editor` artifact |

The AI controls are disabled placeholders in Phase 2. No provider, network, file-writing, or asset-generation code exists yet.

---

## Phase 2.1 — Phone dock layout fix

Phone testing showed the fixed header and footer labels wrapping one character per line. The dock is now responsive:

| Path | Type | Change |
|---|---|---|
| `modules/ritya_ai/addon/ui/ritya_dock.gd` | M | Scrollable root with 360 px minimum width, ellipsized header/footer labels, full-screen Expand/Close overlay, scrollable 44 px touch tab strip |
| `modules/ritya_ai/addon/ui/ui_kit.gd` | M | 80 px minimum for single-line labels with ellipsis, 120 px minimum for wrapped paragraphs, `HFlowContainer` helper, 44 px buttons |
| `modules/ritya_ai/addon/ui/tabs/model_studio_tab.gd` | M | Format chips wrap in a flow container |
| `modules/ritya_ai/addon/ui/tabs/world_builder_tab.gd` | M | Seed/budget fields and layer toggles wrap in flow containers |
| `modules/ritya_ai/addon/bootstrap.gd` | M | Fallback message keeps a readable minimum width |
| `modules/ritya_ai/addon_tests/run_tests.gd` | M | 64 checks, including 280/360/480 px layout assertions for every tab |
| `modules/ritya_ai/editor/ritya_ai_plugin.cpp` | M | `EditorDock` minimum width is 360 px |

---

## Phase 2.2 — Stable Android debug signing

Earlier Android CI jobs generated a new debug keystore for every run, so APKs from different runs had different signers and could not update each other. The Android workflow now keeps the keystore in the workspace and caches it:

| Path | Type | Change |
|---|---|---|
| `.github/workflows/android_builds.yml` | M | `ANDROID_USER_HOME` points at `${{ github.workspace }}/.android`; `actions/cache` stores `.android/debug.keystore` under `ritya-android-debug-keystore-v2` |

Verified in runs `47772994200` (key created and cached) and `47787316486` (cache restored; identical signer certificate SHA-256 `6bf12e78c05ba563ec71a0a264454166006e79377269251078ccc0e2ddc3a091`). No application code or Godot core files changed.

---

## Planned engine touch points

These are the only core files expected to change; each will be logged with the exact diff when implemented.

| File | Phase | Purpose |
|---|---|---|
| `version.py` | 2 | Product name shown in window title/version string; Godot version fields unchanged |
| `editor/editor_node.cpp` | 2 | Prefix window title with Ritya product name (or use version name only if sufficient) |
| `main/splash_editor.png` | A | Ritya editor splash (upstream has no editor splash asset in this tag; absence disables it) |
| `editor/themes/editor_theme_manager.cpp` | 2 | Add optional "Ritya Dark" preset; stock presets untouched |
| `editor/gui/editor_about.cpp` | 2 | Attribution section for Ritya while retaining Godot credits |
| `platform/android/java/editor/build.gradle` | 9 | Application ID/label, ARM64 config |
| `platform/android/java/editor/src/main/AndroidManifest.xml` | 9 | Cleartext policy for local providers, app metadata |
| Android `res/` assets | 9 | Launcher icon, splash |
| `modules/ritya_ai/**` | 2+ | New engine module (additive only) |

Non-goals: rewriting EditorNode, replacing the scene system, changing GDScript semantics, removing addons, or altering upstream export templates.

---

## Module manifest (planned)

```
modules/ritya_ai/config.py
modules/ritya_ai/SCsub
modules/ritya_ai/register_types.cpp
modules/ritya_ai/editor/ritya_ai_plugin.cpp|h
modules/ritya_ai/editor/ritya_ai_bundle.cpp|h
modules/ritya_ai/addon/**          (embedded at build time)
modules/ritya_ai/addon_tests/**    (not embedded)
```

Upstream modules are unchanged. Module is enabled by default but can be disabled with `module_ritya_ai_enabled=no`; the engine must still build and run stock in that case.

---

## Release verification

For each milestone, record:

- base commit and branch,
- `git diff --stat 4.7.2-stable`,
- build workflow run URL,
- test results,
- APK checksum (when applicable).

This log is updated in the same commit as the change it describes.
