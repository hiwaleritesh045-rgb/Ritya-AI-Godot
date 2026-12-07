# Phase 1 Report — Environment Audit and Engine Inspection

Date: 2026-12-07
Baseline: Godot `4.7.2-stable`, commit `ed1daf0bf001b61586d9930840f2f1394092c079`
Fork: `hiwaleritesh045-rgb/Ritya-AI-Godot`, branch `ritya-ai-studio`

---

## 1. Development environment

| Item | Value | Assessment |
|---|---|---|
| Kernel | Linux 5.10.246-android12 (aarch64) | Android-based Pocket Linux |
| Distro | Debian GNU/Linux 13 (trixie) | Usable userspace |
| CPU | 8× Cortex-A55 @ up to 1.96 GHz | Slow for engine compilation |
| RAM | 7.2 GiB total, ~2.3 GiB available; 8 GiB swap | Below Godot's comfortable build range |
| Disk | 105 GB total, 27 GB free | Tight for engine + Android builds |
| Python | 3.13.5 | OK |
| Git | 2.47.3 | OK |
| Java | OpenJDK 21.0.13 | Android build expects JDK 17 |
| C/C++ toolchain | gcc, clang, make, cmake, pkg-config all missing | Cannot compile locally |
| SCons | missing; pip missing | Cannot build locally |
| Android SDK | partial (`build-tools 34.0.0`, cmdline-tools, platform-tools, platforms) | Missing SDK 36/build-tools 36.1 |
| Android NDK | missing | Required for Android native libs |
| adb | missing | Device deploy needs install |

**Decision:** compile and package on GitHub Actions (Ubuntu 24.04) using the official Godot build matrix. Local work focuses on GDScript features, tested with a stock Godot 4.7.2 ARM64 binary. This matches the constraint stated in the project brief and avoids unreliable local engine builds.

---

## 2. Source acquisition

- Fork created server-side from `godotengine/godot` to avoid uploading ~2 GB of upstream history.
- Shallow clone of tag `4.7.2-stable` at 438 MB checkout.
- Local branch `ritya-ai-studio` created from the stable tag; `master` remains the upstream development branch.
- License files verified intact: `LICENSE.txt` (MIT), `COPYRIGHT.txt`, `AUTHORS.md`.

| Metric | Count |
|---|---|
| Tracked files (checkout) | 13,989 |
| C/C++ files | 6,627 |
| C/C++ lines | ~3,193,648 |
| GDScript files | 690 |
| Editor SVG icons | 1,024 |
| Modules (directories) | ~55 |

---

## 3. Architecture inspection

### Top level

`core/`, `scene/`, `servers/`, `drivers/`, `modules/`, `editor/`, `platform/`, `main/`, `tests/`, `thirdparty/`, `doc/`, `.github/`.

### Editor

- `editor/editor_node.cpp` builds the editor UI, manages docks, and instantiates native editor plugins at startup (`EditorPlugins::create(i)`).
- `editor/plugins/editor_plugin.h` exposes `EditorPlugins::add_by_type<T>()`, used by modules such as CSG (`modules/csg/register_types.cpp`, `MODULE_INITIALIZATION_LEVEL_EDITOR`).
- Project addons load from `res://addons/<name>/plugin.cfg`; this is per-project and not suitable for a globally integrated studio.
- `editor/themes/editor_theme_manager.cpp` controls color presets (base color, accent, contrast), allowing a Ritya preset without replacing the theme system.
- `editor/editor_node.cpp::_update_title()` appends `GODOT_VERSION_NAME` to the window title.
- `main/splash_editor.png` does **not** exist in 4.7.2; `SConstruct` disables the editor splash when the file is absent. Adding it enables a branded splash without code changes.
- `main/main_builders.py` compiles splash/icon PNGs into generated headers.

### Android

- `platform/android/java/app/config.gradle`: compile SDK 36, min SDK 24, target SDK 36, build-tools 36.1.0, **NDK 29.0.14206865**, JDK 17.
- Editor APK project: `platform/android/java/editor`, application ID `org.godotengine.editor.v4`, label `Godot Engine 4` via manifest placeholder.
- Build flow: `scons platform=android target=editor arch=arm64` → `./gradlew generateGodotEditor` → APK copied to `bin/android_editor_builds/`.
- Official CI: `.github/workflows/android_builds.yml` (Ubuntu 24.04, JDK 17, swappy, SCons, Gradle, artifact upload).

### Build/CI baseline

- Official Linux/Android/Web/etc. workflows are present and reusable.
- SCons 4.10.1 is pinned in `.github/actions/godot-deps`.
- Tests use doctest (`tests=yes`, `--test`) and headless editor scripts.

---

## 4. Key design decisions

1. **Isolated module** (`modules/ritya_ai/`) registered as a native editor plugin. No invasive EditorNode patch is required for the AI dock.
2. **GDScript feature layer** embedded into the module at build time and extracted to a versioned `user://` cache. This keeps AI/UI iteration fast and testable on the current device with a stock editor, while still shipping inside the Android APK.
3. **Provider abstraction** with OpenAI-compatible/OpenRouter/local adapters, configurable endpoints, secure storage, and explicit error states.
4. **Approval-first mutations**: diff/scene preview, explicit apply, undo-aware writes, parse/import verification.
5. **Honest failure states** for 3D generation: no provider → disabled UI; failure → no fake asset.
6. **CI-first builds** for Linux and Android ARM64; GDScript tests run locally/CI without engine compilation.
7. **Minimal branding patches**, all logged in `docs/MODIFICATIONS.md`; upstream MIT notices preserved; name marked unofficial.

---

## 5. Phase 1 deliverables

- [x] Fork `Ritya-AI-Godot` created under the authenticated account.
- [x] Godot 4.7.2 source cloned and inspected.
- [x] Environment audited (CPU/RAM/disk/toolchain/SDK).
- [x] Architecture documented, including exact integration points.
- [x] Roadmap with phases, acceptance tests, and risks.
- [x] Build, provider, security, and modification documentation.
- [x] License/attribution preserved and documented.
- [x] Working branch `ritya-ai-studio` prepared for Phase 2.

**Verification performed**

- `git log` confirms base commit `ed1daf0f` ("Bump version to 4.7.2-stable").
- `LICENSE.txt` contains the upstream MIT text and copyright lines.
- Documented paths were checked against the cloned tree (module registration, plugin registry, theme manager, Android Gradle config, CI workflows).
- No engine source modified in this phase.

---

## 6. Risks and open questions

| Risk | Status / plan |
|---|---|
| No local compiler/NDK | CI builds; confirm workflow in Phase 2 |
| `user://` GDScript loading path in editor plugin | Prototype at start of Phase 2; PCK fallback documented |
| Android cleartext HTTP for local LLMs | Add constrained network security config in Phase 3/9; warn in UI |
| Running/validating Android UI without a test device | Use connected ARM64 phone via adb; if unavailable, CI build + user device test |
| GitHub Actions runtime for full Android editor | Cache native libs; arm64-only; monitor minute usage |
| LLM/provider variability | Mock tests + schema validation; no feature marked done without real call test |

---

## 7. Next phase

Phase 2 scope:

1. Create `modules/ritya_ai/` skeleton and native plugin bootstrap.
2. Validate embedded addon extraction + GDScript plugin loading.
3. Build the five-tab Ritya dock and professional dark theme.
4. Add branding: title, splash, About attribution, project manager text.
5. Add Linux CI compile + headless smoke test; GDScript test runner.
6. Produce screenshots and update the modification log.
