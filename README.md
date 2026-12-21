# caelestia-android-port

Porting [Caelestia Shell](https://github.com/caelestia-dots/shell) (Quickshell / Qt6 QML) to Android ARM64 using a `Quickshell` compatibility shim, a single-Activity layer compositor, and native dual-desktop support.

## Structure

- `app/` — Qt 6.10 Android MVP project (`CMakeLists.txt`, C++ `PanelWindow` / `WlrLayershell` attached types, `AndroidBridge` JNI layer, Kotlin host, and `Quickshell` + `Caelestia.{Scheme,Services}` shims)
- `app/cmake/upstream-plugins.cmake` — Android-safe build script for upstream C++ QML modules (`Caelestia`, `Blobs`, `Shaders`, `Settings`, `State`, `Config`, `I18n`) backed by pure-Qt `caelestia-lib/src/{utils,config}` (excludes `DBus`, `PipeWire`, `aubio`, `cava`, `lm-sensors`, `FFmpeg`, `Wayland`)
- `DEPENDENCY_AUDIT.md` — static dependency audit of `caelestia-dots/shell`, `caelestia-dots/lib`, and `soramanew/m3shapes`
- `audit.py` — reproducible static audit script
- `docs/build-android.yml` — GitHub Actions workflow template (copy to `.github/workflows/build-android.yml` to build `mvp` and `upstream-plugins` ARM64 APKs)

## Dual-Desktop Modes

Declared in `app/android/AndroidManifest.xml`:

1. `MainActivity` (`CATEGORY_LAUNCHER`) — App-style dual desktop coexisting with the OEM launcher.
2. `HomeAlias` (`<activity-alias>`, `CATEGORY_HOME`, disabled by default) — dynamically toggleable primary HOME entry.
3. `SecondaryDisplayActivity` (`CATEGORY_SECONDARY_HOME`) — Android 10+ native desktop for secondary / external displays.

## Local Validation

```bash
python3 app/verify_scaffold.py
```
