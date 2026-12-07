# Phase 2 Report — Module, UI Shell, Branding

Status: implementation complete; dock layout reworked for phone widths and verified by CI (Linux editor smoke test and Android ARM64 build). On-device check of the new APK is pending; the signed APK and install steps are in §4.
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

Design: dark cards, teal accent, container-based responsive layout. The dock root is a `ScrollContainer` with a 360 px minimum width and 480 px minimum height; horizontal scrolling is disabled so content reflows instead of sliding off-screen. Single-line labels keep an 80 px minimum and ellipsize (`OVERRUN_TRIM_ELLIPSIS`); wrapped paragraphs keep a 120 px minimum. The header shows the full product name and a 44 px **Expand** button that opens the panel as a full-screen overlay with a **Close** button. The five tabs use a horizontally scrollable strip of 44 px touch buttons; the stock tab bar is hidden. Format chips and world layers use `HFlowContainer` so they wrap. Shared styles live in `ui/ui_kit.gd`; no `.tscn` or external font assets.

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
RITYA_AI_TESTS: 64 checks passed
```

Coverage:

- every `.gd` file parses (including `reload()` verification),
- bootstrap loads and instantiates from a cached path,
- dock root is a `ScrollContainer` with horizontal scrolling disabled and a combined minimum width of at least 360 px (the native `EditorDock` also enforces 360 px),
- exactly five tabs with correct titles; the stock tab bar is hidden,
- the touch tab strip scrolls horizontally and every tab button is at least 44 px tall,
- the product title and version label are single-line and use ellipsis,
- **Expand** opens a full-screen overlay and **Close** removes it,
- for requests of 280, 360, and 480 px, and for all five tabs: the dock keeps at least 360 px, every visible `Label` is at least 80 px wide, wrapped labels are at least 120 px and no narrower than their longest word, and single-line labels use ellipsis,
- "Generate with AI" and "Test connection" exist and remain disabled.

The C++ module cannot be compiled on the current device (no Clang/NDK). CI is the verification path.

---

## 3. CI

| Workflow | Purpose |
|---|---|
| `ritya-gdscript.yml` | Downloads official Godot 4.7.2 and runs the 64 headless checks |
| `ritya-linux.yml` | Builds the Linux editor with the module, runs headless editor smoke test, asserts `RITYA_AI: dock ready` |
| `runner.yml` / `android_builds.yml` | Upstream aggregator restricted to static checks plus the Android ARM64 editor build; publishes the `android-editor` artifact |

Smoke test also fails on `SCRIPT ERROR`, bundle load failures, or plugin fallback messages.

Last verified: run [`47772994200`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47772994200) on commit `bb21ac5` — static checks and the Android ARM64 editor succeeded. A workflow-dispatch build, run [`47787316486`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47787316486), then restored the cached debug keystore and reproduced the same signer. The Linux editor build last passed in run [`47767413853`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47767413853) on commit `8a9a0d7`; changes since then are limited to the Android signing workflow and documentation.

---

## 4. Android editor artifact

The fork's upstream workflow now builds only the Android ARM64 editor. The APK is published as the `android-editor` artifact of the Android Builds run (with separate Horizon OS and PICO variants).

Verified build — run [`47772994200`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47772994200), commit `bb21ac5`:

| Property | Value |
|---|---|
| File | `android_editor_builds/android_editor-android-debug.apk` |
| Size | 179,465,453 bytes (171.2 MiB) |
| SHA-256 | `1469a602bfc047be4936feca3e588fdf0f58585f853c84793bf4fab81925aff6` |
| Package | `org.godotengine.editor.v4.debug` |
| Version | `40702500` / `4.7.2.stable` |
| SDK | min 24, target 36 |
| ABI | `arm64-v8a` |
| Signature | APK Signature Scheme v2; signer certificate SHA-256 `6bf12e78c05ba563ec71a0a264454166006e79377269251078ccc0e2ddc3a091` |

`apksigner verify` passes, `zipalign -c -v 4` passes, and the artifact zip has no CRC errors.

Each CI job previously generated a fresh Android debug keystore, so APKs from different runs had different signers and could not update each other. The Android workflow now sets `ANDROID_USER_HOME` to `${{ github.workspace }}/.android` and caches `.android/debug.keystore` under `ritya-android-debug-keystore-v2`. Run `47772994200` created and saved that key (2,716 bytes). The follow-up dispatch, run [`47787316486`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47787316486), logged `Cache restored from key: ritya-android-debug-keystore-v2` and produced `android_editor-android-debug.apk` with SHA-256 `02380cb5e907dc80e83bb4baa54ff236d2e3ee225b14459428027ddf63759bd1`; its signer certificate is identical to run `47772994200`, proving the debug signature is stable across CI builds.

### Installing on the phone

The 42.39 MB APK previously copied to the phone is a truncated download, not a smaller valid build. The complete APK is 179,465,453 bytes. The 55.55 MB `.aab` is also incomplete, and an AAB is not directly installable.

1. Download the `android-editor` artifact from run [`47787316486`](https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot/actions/runs/47787316486) or with `gh run download 47787316486 -n android-editor`, then unzip it.
2. Check the APK before installing: `sha256sum android_editor-android-debug.apk` must print `02380cb5e907dc80e83bb4baa54ff236d2e3ee225b14459428027ddf63759bd1` (for this run), and the file size must be 179,465,453 bytes.
3. **Back up projects saved inside the editor.** Earlier builds used different debug keys, so Android rejects an in-place update with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Uninstalling removes the app's private data.
4. Remove the old install and install the complete APK:

   ```
   adb uninstall org.godotengine.editor.v4.debug
   adb install android_editor-android-debug.apk
   ```

   Without `adb`, uninstall the old app in Android settings, then open the APK on the phone and allow installs from that source.

The responsive dock rebuild must be verified on-device before Phase 3 starts.

---

## 5. Known limitations

- Native plugin + embedded bundle is validated only after the CI Linux build succeeds.
- The dock layout is verified headlessly at 280/360/480 px; no screenshot from a running native editor is stored in the repository.
- The responsive dock fix is built into the new Android artifact; the on-device pass is still pending.
- The first install of a cached-key APK requires uninstalling builds signed with earlier CI keys; app-private projects must be backed up first.
- No provider settings persist yet; fields are disabled placeholders.
- Editor splash is 1024×576; very small windows may clip it (Godot disables splash stretching).

---

## 6. Next phase

Phase 3 implements:

- settings + secret storage,
- provider adapters and connection tests,
- a mock HTTP test server,
- enabling the Settings and Assistant controls with real requests,
- token accounting and redaction.
