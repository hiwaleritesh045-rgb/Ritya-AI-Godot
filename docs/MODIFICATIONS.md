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
