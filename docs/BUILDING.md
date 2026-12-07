# Building Ritya AI Godot Studio

Baseline: Godot `4.7.2-stable`. Upstream build documentation still applies; this page covers the combinations used by Ritya and the CI setup.

---

## 1. Host requirements

### Linux editor (CI validation target)

| Item | Version / note |
|---|---|
| OS | Ubuntu 24.04 or Debian 13 (x86_64 or arm64) |
| Python | 3.10+ (3.13 used locally) |
| SCons | 4.10.1 (CI default) |
| Compiler | Clang 18+ or GCC 13+ |
| RAM | 8 GB minimum for linking, 16 GB recommended |
| Disk | ~10 GB for source + build artifacts |

Debian/Ubuntu packages (example):

```bash
sudo apt-get update
sudo apt-get install -y build-essential clang lld scons pkg-config \
  libx11-dev libxcursor-dev libxinerama-dev libxi-dev libxrandr-dev \
  libgl1-mesa-dev libglu1-mesa-dev libegl1-mesa-dev libfontconfig1-dev \
  libdbus-1-dev libudev-dev libasound2-dev libpulse-dev libspeechd-dev \
  libwayland-dev wayland-protocols libdecor-0-dev
```

### Android editor APK (CI target)

| Item | Version (must match 4.7.2) |
|---|---|
| JDK | 17 (CI uses Temurin 17) |
| Android SDK platform | 36 |
| Android build-tools | 36.1.0 |
| Android NDK | 29.0.14206865 |
| SCons | 4.10.1 |
| Python | 3.10+ |
| Gradle | wrapper in `platform/android/java` |

Values are defined in `platform/android/java/app/config.gradle` and `platform/android/detect.py`. Keep them unchanged unless the upstream baseline is upgraded.

### Local development device (current)

The current device is an ARM64 Android/Pocket Linux environment:

- 8× Cortex-A55, 7.2 GB RAM (≈2.3 GB free), 27 GB free disk
- Debian 13 userspace, Python 3.13, JDK 21
- Android SDK partial (build-tools 34), **no NDK**
- **No C/C++ compiler, make, cmake, or SCons**

It is not suitable for compiling Godot or building an APK locally. Use GitHub Actions for engine builds. GDScript-only testing can still run locally with a stock Godot 4.7.2 ARM64 binary.

---

## 2. Get the source

```bash
git clone https://github.com/hiwaleritesh045-rgb/Ritya-AI-Godot.git
cd Ritya-AI-Godot
git switch ritya-ai-studio
```

The fork is a shallow-tracking checkout of the upstream stable tag. To add full history:

```bash
git fetch --unshallow
git remote add upstream https://github.com/godotengine/godot.git
git fetch upstream --tags
```

---

## 3. Linux editor build

```bash
scons platform=linuxbsd target=editor dev_mode=yes -j"$(nproc)"
```

Output: `bin/godot.linuxbsd.editor.x86_64` (or `.arm64`).

Headless smoke test:

```bash
./bin/godot.linuxbsd.editor.x86_64 --headless --editor --quit
```

With tests compiled in:

```bash
scons platform=linuxbsd target=editor tests=yes dev_mode=yes -j"$(nproc)"
./bin/godot.linuxbsd.editor.x86_64 --test
```

---

## 4. Android ARM64 editor APK

### Prerequisites

```bash
export ANDROID_HOME="$HOME/android-sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/29.0.14206865"
```

Install packages with `sdkmanager`:

```bash
sdkmanager "platforms;android-36" "build-tools;36.1.0" "ndk;29.0.14206865" "platform-tools"
```

### Native libraries

```bash
python ./misc/scripts/install_swappy_android.py

scons platform=android target=editor arch=arm64 \
  dev_mode=yes module_text_server_fb_enabled=yes swappy=yes -j"$(nproc)"
```

For a release build, replace `dev_mode=yes` with `production=yes` and supply signing settings. Debug/unsigned builds are for artifacts and testing only.

### Gradle APK

```bash
cd platform/android/java
./gradlew generateGodotEditor
cd ../../..
ls -l bin/android_editor_builds/
```

The generated APK(s) are copied to `bin/android_editor_builds/`. Install on a device:

```bash
adb install -r bin/android_editor_builds/*.apk
```

Ritya Phase 9 will set:

- application ID `com.ritya.aistudio`
- label `Ritya AI Godot Studio`
- ARM64-only native libs
- custom adaptive icon and splash

Signing keys must come from environment variables/CI secrets. Never commit a keystore.

---

## 5. GDScript bundle tests (no engine compile)

The UI/feature code lives in `modules/ritya_ai/addon/` and is testable with a stock editor:

```bash
# Download Godot 4.7.2 linux_arm64 (or linux_x86_64) once
godot --headless --path modules/ritya_ai/addon_tests --script res://run_tests.gd
```

Provider tests start a local mock server (Python) and assert success, 401, timeout, truncated stream, and malformed JSON behavior. No real API key is required.

---

## 6. GitHub Actions

Planned workflows (Phase 2+):

| Workflow | Trigger | Output |
|---|---|---|
| `ritya-linux.yml` | push/PR touching Ritya code, manual | Linux editor binary + test results |
| `ritya-gdscript.yml` | push/PR, manual | Headless addon tests (fast) |
| `ritya-android.yml` | manual, tags | ARM64 APK artifact |
| `ritya-release.yml` | tag `v*` | Signed APK + SHA-256 + GitHub Release |

The Android workflow mirrors upstream `.github/workflows/android_builds.yml`:

- JDK 17, SCons, SDK 36, NDK 29.0.14206865
- swappy download, `scons platform=android target=editor arch=arm64`
- `./gradlew generateGodotEditor`
- artifact from `bin/android_editor_builds/`
- optional signing via secrets

Release workflow only runs after build + `apksigner verify` succeed. Unsigned/failed builds are never published as stable releases.

---

## 7. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `scons: command not found` | `python3 -m pip install scons==4.10.1` (or `apt install scons`) |
| Missing `X11/Xlib.h` | Install X11 development packages listed above |
| NDK version mismatch | Install exactly `29.0.14206865`; check `ANDROID_NDK_HOME` |
| Gradle cannot find `libgodot_android.so` | Run the SCons Android build **before** `generateGodotEditor` |
| Out of memory during link | Reduce `-j`, close apps, or use CI; 8 GB is the practical minimum |
| Editor crashes on splash | Delete stale `main/splash_editor.gen.h` and rebuild |
| APK installs but Ritya dock missing | Check `adb logcat` for bundle extraction errors; see `docs/MODIFICATIONS.md` |

---

## 8. Upstream references

- Official compilation guide: <https://docs.godotengine.org/en/stable/contributing/development/compiling/>
- Android editor build: `platform/android/README.md`
- CI workflows: `.github/workflows/linux_builds.yml`, `android_builds.yml`
