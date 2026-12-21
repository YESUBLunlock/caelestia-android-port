# Caelestia Shell Android 移植静态依赖审计报告

- **上游仓库**：`https://github.com/caelestia-dots/shell`
- **审计提交**：`392906c`（shallow clone `--depth 1`）
- **目标架构**：路线一（Qt6 for Android + Quickshell-Android Shim + Kotlin/JNI 宿主层）
- **原始数据**：[audit_data.json](file:///data/user/0/com.agy/files/.gemini/antigravity-app/scratch/caelestia-android-port/audit_data.json)
- **审计脚本**：[audit.py](file:///data/user/0/com.agy/files/.gemini/antigravity-app/scratch/caelestia-android-port/audit.py)

---

## 1. 代码规模与模块耦合度概览

| 指标 | 数值 | 说明 |
| :--- | ---: | :--- |
| QML 文件总数 | **298** | **42,970 行** |
| 纯 UI QML（无 `import Quickshell*`） | **165** | 占 **55.4%**，原则上可直接复用 |
| 含 `import Quickshell*` 的 QML | **133** | 占 **44.6%**（但大量仅导入 `Quickshell` 取 `ShellScreen` / `ScriptModel` / `Singleton`） |
| JS 文件总数 | **2** | `utils/scripts/fuzzysort.js` (706L), `utils/scripts/fzf.js` (1,308L) |
| C++ 文件总数 | **213** | **33,961 行**（含 `plugin/3rdparty/rgbcx` 4 文件 / 5,498 行） |
| 外部 QML 依赖 | **1** | `M3Shapes`（`github:soramanew/m3shapes`，17 文件） |
| 外部核心 C++ 依赖 | **1** | `caelestia-lib`（`github:caelestia-dots/lib`） |
| Qt 最低版本要求 | **6.10** | `qt_standard_project_setup(REQUIRES 6.10)` |
| Shader 目标 | **GLSL 300es, 330** | 全部 3 处 `qt_add_shaders` 均已原生支持 OpenGL ES 3.0 |

### 按模块目录分布

| 目录 | QML 文件 / 行数 | 含 Quickshell 导入 | 纯 QML 占比 | Android 处理策略 |
| :--- | ---: | ---: | ---: | :--- |
| `components` | 11 / 564L | 1/11 | 90.9% | 直接复用 |
| `components/annotation` | 5 / 1,421L | 1/5 | 80.0% | 直接复用（截图批注，P2） |
| `components/containers` | 5 / 250L | 1/5 | 80.0% | 适配 `StyledWindow` 后复用 |
| `components/controls` | 24 / 3,222L | 3/24 | 87.5% | 直接复用（`ColourPicker` 替换 `wl-copy`） |
| `components/effects` | 5 / 139L | 1/5 | 80.0% | 直接复用 |
| `components/filedialog` | 7 / 1,147L | 2/7 | 71.4% | 后期可改接 Android SAF（P2） |
| `components/misc` | 1 / 8L | 1/1 | 0.0% | `CustomShortcut.qml` 改为空 Stub |
| `components/widgets` | 11 / 1,470L | 4/11 | 63.6% | 直接复用（`CoverArt` 等依赖 `M3Shapes`） |
| `modules/nexus` | 66 / 9,459L | 19/66 | 71.2% | 设置中心，大部分 UI 可复用，P1/P2 按页接入 |
| `modules/dashboard` | 24 / 3,808L | 9/24 | 62.5% | 面板 UI 可复用，P1 接媒体/天气/性能 |
| `modules/utilities` | 10 / 1,584L | 4/10 | 60.0% | 快捷工具/录屏卡片，P1/P2 |
| `modules/lock` | 17 / 2,622L | 8/17 | 52.9% | 锁屏 UI 可作桌面时钟/预览，免 Root 无法替换系统锁屏 |
| `modules/notifications` | 2 / 268L | 1/2 | 50.0% | P1 对接 `NotificationListenerService` |
| `modules/osd` | 2 / 247L | 1/2 | 50.0% | P1 对接音量/亮度回调 |
| `modules/overlays` | 10 / 1,582L | 5/10 | 50.0% | 区域截屏/取色，P2 |
| `modules/session` | 2 / 174L | 1/2 | 50.0% | 电源菜单（无 Root 降级或接 Shizuku） |
| `modules/launcher` | 14 / 1,466L | 8/14 | 42.9% | P1 核心：接 `PackageManager` 替换 `.desktop` |
| `modules/sidebar` | 5 / 461L | 3/5 | 40.0% | P1 通知栏/快捷面板 |
| `modules/background` | 3 / 438L | 2/3 | 33.3% | **P0 必跑通**：壁纸 + 时钟 + 可视化 |
| `modules/bar` | 32 / 5,193L | 23/32 | 28.1% | **P0 必跑通**：状态栏，需重做竖屏/触控适配 |
| `modules/windowinfo` | 4 / 533L | 3/4 | 25.0% | Hyprland 强耦合，P2 Stub 或对接 Freeform |
| `modules/drawers` | 7 / 1,045L | 6/7 | 14.3% | **P0 核心壳层**：将 `PanelWindow` 映射为分层 `Item` |
| `daemons` | 7 / 692L | 7/7 | 0.0% | 逐个 Stub 或路由到 Android 服务 |
| `services` | 12 / 4,244L | 12/12 | 0.0% | **Shim 替换主战场** |
| `utils` | 7 / 639L | 6/7 | 14.3% | 替换 `SysInfo.qml` / `Paths.qml` |
| `shell.qml` | 1 / 61L | 1/1 | 0.0% | 入口，仅做极小裁剪 |
| `plugin/src/Caelestia` | C++ 200 / 28,024L | — | — | 按子模块分级编译/裁剪 |
| `plugin/src/util` | C++ 9 / 439L | — | — | 基础工具，可直接编译 |
| `plugin/3rdparty/rgbcx` | C++ 4 / 5,498L | — | — | 纯 C++ 纹理压缩，可直接编译 |

---

## 2. CMake / Qt6 / 原生 C++ 插件依赖分级

上游 `plugin/CMakeLists.txt` 依赖以下 Qt6 组件与系统库：

### Qt6 组件
`ShaderTools`, `Core`, `Qml`, `Gui`, `Quick`, `QuickControls2`, `Concurrent`, `Sql`, `Network`, `Multimedia`（**Android 原生支持**），以及 `DBus`（**Android 不支持，仅 `Caelestia.Services/sessionmanager.cpp` 使用**）。

### 12 个 C++ QML 子模块分级

| 子模块 URI | C++ / Shader 关键依赖 | Android 分级 | 处理建议 |
| :--- | :--- | :--- | :--- |
| `Caelestia.Blobs` | `Qt::Quick` + `blob.vert/frag` (`300es,330`) | **A - 直接编译** | 零平台依赖，核心流体背景/形态动效 |
| `Caelestia.Shaders` | `Qt::Gui` + 30 个 GLSL shader (`300es,330`) | **A - 直接编译** | 零平台依赖 |
| `Caelestia.State` | `Caelestia.Settings` | **A - 直接编译** | 零平台依赖 |
| `Caelestia.Settings` | `caelestia/utils/filewatcher.hpp` | **B - 轻改编译** | 用 `QFileSystemWatcher` 替换 `caelestia::FileWatcher` |
| `Caelestia.Config` | `caelestia/config/config.hpp`, `filewatcher.hpp` | **B - 轻改编译** | 246 个 QML 文件引用，P0 必需；提供精简版 `LibConfig` Stub |
| `Caelestia.I18n` | `caelestia-util`, `caelestia-config` | **B - 轻改编译** | 120 个 QML 文件引用，P0 必需 |
| `Caelestia.Models` | `Qt::Sql`, `Qt::Multimedia`, `caelestia/utils/{cache,process}.hpp` | **B - 轻改编译** | 保留通知与列表模型，替换 `process.hpp` |
| `Caelestia.Scheme` | `caelestia/{config,scheme,theme,wallpaper,media,utils}` | **B - 重要移植** | 187 个 QML 文件引用；交叉编译 `caelestia-lib` 的 `scheme`/`wallpaper` 或用 `material-color-utilities` 替代 |
| `Caelestia.Components` | `caelestia/screenshot/screenshot.hpp`（仅 2 文件） | **B - 轻改编译** | 裁剪 `screencapture.cpp` / `imageexporter.cpp` 后 16/18 源码可直接编 |
| `Caelestia.Multimedia` | `rgbcx`, `caelestia/{media,utils}` | **B - 轻改编译** | 可先保留图片加载/缓存，剥离桌面视频解码依赖 |
| `Caelestia` (`caelestia-core`) | `libqalculate`（仅 `qalculator.cpp`） | **B - 轻改编译** | P0 裁剪 `qalculator.cpp`（或后期交叉编译 `libqalculate`） |
| `Caelestia.Services` | `libpipewire-0.3`, `aubio`, `libcava`, `lm-sensors`, `Qt::DBus`, `caelestia/record` | **C - 需重写/桥接** | 不在 Android 编译 Linux 音频/传感器库；改由 Android JNI Provider 提供同名 QML 接口 |

### 外部依赖 `caelestia-lib` 头文件影响面
仅 18 个 C++ 源文件引用了 `caelestia-lib`，且集中在 8 个子目录：
- `caelestia/utils/*`（10 文件：主要是 `filewatcher.hpp`、`cache.hpp`、`process.hpp`，最易用 Qt 原生类替身替代）
- `caelestia/config/*`（5 文件：`Config/libconfig.cpp`, `Scheme/*`）
- `caelestia/media/*`（4 文件：`Multimedia/*`, `Scheme/wallpapers.hpp`）
- `caelestia/scheme/*`（3 文件：`Scheme/*`）
- `caelestia/wallpaper/*`（2 文件：`Scheme/{colours,wallpapers}.cpp`）
- `caelestia/screenshot/*`（2 文件：`Components/{imageexporter,screencapture}.cpp`）
- `caelestia/theme/*`（1 文件：`Scheme/colours.cpp`）
- `caelestia/record/*`（1 文件：`Services/recorder.cpp`）

### 外部依赖 `M3Shapes`
共 **17 个 QML 文件**使用 `import M3Shapes`（主要用于 `LoadingIndicator`、`CoverArt`、`NotifAvatar`、`Workspace`、`Calendar`、`User`、`BackgroundShapes`、`CoverVisualiser`、`HeroCard`、`Resources`、锁屏输入框/头像/天气预报）。建议直接随项目交叉编译 `github:soramanew/m3shapes`（Qt6/QML 图形模块）。

---

## 3. Quickshell 模块与 API 清单

### 12 个被导入的 `Quickshell*` 模块

| 模块 | 引用文件数 | 优先级 | Android Shim 映射策略 |
| :--- | ---: | :---: | :--- |
| `Quickshell` | 116 | **P0** | 核心运行时：`ShellRoot`, `ScriptModel`, `ShellScreen`, `Singleton`, `Variants`, `Scope`, `QsWindow`, `Quickshell.{iconPath,execDetached,env,shellDir,shellPath,screens,clipboardText}` |
| `Quickshell.Wayland` | 13 | **P0** | `WlrLayer`, `WlrKeyboardFocus`, `ExclusionMode`, `Region`（P0 枚举/区域占位）；`ScreencopyView`, `WlSessionLock*`, `Idle*`（P2 Stub/降级） |
| `Quickshell.Hyprland` | 11 | **P0(Stub)/P2** | `Hyprland.*`, `HyprlandMonitor`, `HyprlandWorkspace`, `HyprlandToplevel`：无 Root 下映射为虚拟分页/空 Stub；Shizuku/Root 下对接 Freeform 窗口 |
| `Quickshell.Io` | 10 | **P0** | `Process`, `StdioCollector`, `SplitParser`（命令拦截路由到 JNI）, `FileView`（映射 `QFile`）, `IpcHandler`（内部事件总线） |
| `Quickshell.Widgets` | 10 | **P0** | `IconImage`, `ClippingWrapperRectangle`, `WrapperMouseArea`（纯 QtQuick 封装即可） |
| `Quickshell.Services.UPower` | 7 | **P1** | `UPower.{displayDevice,onBattery}`, `UPowerDeviceState` -> Android `BatteryManager` |
| `Quickshell.Bluetooth` | 7 | **P1** | `Bluetooth.{defaultAdapter,devices}`, `BluetoothAdapter`, `BluetoothDevice` -> Android `BluetoothAdapter` |
| `Quickshell.Services.Pipewire` | 4 | **P1** | `Pipewire.{defaultAudioSink,defaultAudioSource,...}`, `PwNode`, `PwObjectTracker` -> Android `AudioManager` |
| `Quickshell.Services.Mpris` | 3 | **P1** | `Mpris.players`, `MprisPlayer`, `MprisPlaybackState`, `MprisLoopState` -> Android `MediaSessionManager` |
| `Quickshell.Services.SystemTray` | 3 | **P2** | `SystemTray.items`, `SystemTrayItem`, `QsMenuOpener` -> 空 Model Stub（Android 无桌面托盘概念） |
| `Quickshell.Services.Notifications` | 2 | **P1** | `NotificationServer`, `NotificationUrgency` -> Android `NotificationListenerService` |
| `Quickshell.Services.Pam` | 1 | **P2** | `PamContext`, `PamResult`（仅 `modules/lock/Pam.qml`）-> 空 Stub 或接 `BiometricPrompt` |

### 高频 Quickshell 符号（按引用文件数排序，Top 25）

| 符号 | 引用文件数 | 引用次数 | 实例化文件数 | 优先级 |
| :--- | ---: | ---: | ---: | :---: |
| `Quickshell` | 133 | 241 | 0 | P0 |
| `ScriptModel` | 32 | 33 | 32 | P0 |
| `ShellScreen` | 26 | 31 | 0 | P0 |
| `Singleton` | 22 | 40 | 19 | P0 |
| `Variants` | 14 | 15 | 14 | P0 |
| `Scope` | 13 | 14 | 13 | P0 |
| `Hyprland` | 12 | 30 | 0 | P0 (Stub) |
| `QsWindow` | 10 | 24 | 0 | P0 |
| `Bluetooth` | 8 | 26 | 1 | P1 |
| `IconImage` | 8 | 8 | 8 | P0 |
| `UPower` | 7 | 36 | 0 | P1 |
| `Process` | 7 | 28 | 6 | P0 |
| `CustomShortcut` | 6 | 19 | 6 | P2 (Stub) |
| `HyprlandToplevel` | 6 | 12 | 0 | P2 (Stub) |
| `Region` | 6 | 8 | 6 | P0 (Stub) |
| `BluetoothDevice` | 6 | 7 | 0 | P1 |
| `DesktopEntry` | 6 | 7 | 0 | P1 |
| `StdioCollector` | 5 | 23 | 5 | P0 |
| `HyprlandMonitor` | 5 | 8 | 1 | P0 (Stub) |
| `PwNode` | 4 | 17 | 0 | P1 |
| `Pipewire` | 4 | 10 | 0 | P1 |
| `WlrLayer` | 4 | 7 | 0 | P0 |
| `WlrKeyboardFocus` | 4 | 7 | 0 | P0 |
| `PersistentProperties` | 4 | 5 | 4 | P0 |
| `DesktopEntries` | 4 | 5 | 0 | P1 |

其他低频但必须声明的 P0/P1 符号：`PanelWindow` (2), `ShellRoot` (2), `FloatingWindow` (3), `LazyLoader` (3), `FileView` (3), `SplitParser` (2), `ExclusionMode` (4), `SystemClock` (1), `IpcHandler` (1), `NotificationServer` (1), `ScreencopyView` (4, P2 Stub), `WlSessionLock` / `WlSessionLockSurface` (3/1, P2 Stub), `IdleInhibitor` / `IdleMonitor` (1/1, P2 Stub), `PowerProfiles` / `PowerProfile` (2/2, P2 Stub), `PamContext` / `PamResult` (1/1, P2 Stub)。

### 关键 `Quickshell.*` 静态成员与方法
- `Quickshell.iconPath`（9 文件 / 17 处）-> 对接 Android `QQuickImageProvider`（按包名返回 App 图标）+ 内置图标回退
- `Quickshell.execDetached`（10 文件 / 15 处）-> 命令拦截器，将特定指令路由到 Android Intent / JNI
- `Quickshell.env`（3 文件 / 11 处）-> 映射到 Android `getFilesDir()` / 虚拟环境变量表
- `Quickshell.screens`（3 文件 / 3 处）-> 返回单屏 `QGuiApplication::screens()` 封装
- `Quickshell.shellDir` / `Quickshell.shellPath`（2 文件 / 6 处）-> 映射到 `assets:/` 或解压后的应用私有目录
- `Quickshell.clipboardText`（1 文件 / 1 处）-> `QGuiApplication::clipboard()->text()`

---

## 4. 外部 CLI 命令清单（比预期少得多）

由于上游已将取色、壁纸分析、截图与录屏逻辑下沉至 `caelestia-lib`，QML 层直接调用外部命令的点非常集中，**非常适合在 `Quickshell.Io.Process` Shim 中拦截路由**：

| 命令 / 二进制 | 出现文件 | 调用场景 | Android 路由方案 |
| :--- | :--- | :--- | :--- |
| `nmcli` | `services/Nmcli.qml`, `services/VPN.qml` | Wi-Fi 扫描、状态监听 | `ConnectivityManager` + `WifiManager`（+ `VpnService` 状态） |
| `sh` (`sys/class/net`) | `services/Nmcli.qml` | 检测物理网卡 | JNI 返回 `wlan0` / 虚拟接口列表 |
| `brightnessctl` | `services/Brightness.qml` | 调节内建屏幕亮度 | `Settings.System.SCREEN_BRIGHTNESS` / `WindowManager.LayoutParams.screenBrightness` |
| `ddcutil` / `asdbctl` | `services/Brightness.qml` | 外接显示器亮度 | Stub 返回空（Android 无需） |
| `hyprctl` | `modules/bar/popouts/kblayout/KbLayoutModel.qml` | 获取键盘布局与设备 | Stub 返回固定布局或 `InputMethodManager` |
| `wl-copy` | `components/controls/ColourPicker.qml`, `modules/launcher/items/CalcItem.qml` | 复制到剪贴板 | `QGuiApplication::clipboard()->setText()` |
| `notify-send` | `modules/dashboard/Wrapper.qml` | 更换头像时发通知 | 应用内 `Toaster` 或 `NotificationCompat` |
| `caelestia --version` / `quickshell --version` | `modules/nexus/pages/AboutPage.qml` | 关于页版本显示 | 返回硬编码移植版字符串 |
| `wrap_term_launch.sh` / 终端 / 播放器 / 文件管理器 | `modules/launcher/services/Apps.qml`, `CalcItem.qml`, `RecordingList.qml` | 通过配置数组启动应用 | 映射为 Android `Intent`（`ACTION_VIEW` / 启动对应 App） |
| 动态命令配置项 | `Actions.qml`, `session/Content.qml`, `IdleMonitors.qml`, `VPN.qml` | 来自 `Config.session.commands.*` 等 | 映射到电源/锁屏/VPN 动作（无 Root 下部分禁用或走 Shizuku） |

### C++ 侧 `QProcess` 使用点（仅 3 处）
1. `plugin/src/Caelestia/Components/imageexporter.cpp`：截图导出（P2 裁剪）
2. `plugin/src/Caelestia/Services/gpu.cpp`：GPU 状态探测（Android 替换或禁用）
3. `plugin/src/Caelestia/Services/recorder.cpp`：调用录屏后端（P2 改接 `MediaProjection`）

---

## 5. Hyprland 与 Linux 系统接口耦合点

### Hyprland 耦合（仅 11 个 QML 文件）
- **集中入口**：`services/Hypr.qml`（233 行），封装了全部 `Hyprland.*` 依赖：
  `activeToplevel`, `dispatch`, `focusedMonitor`, `focusedWorkspace`, `monitorFor`, `monitors`, `refreshMonitors`, `refreshToplevels`, `refreshWorkspaces`, `toplevels`, `workspaces`。
- **窗口控制分发**（`modules/windowinfo/Buttons.qml`）：
  `hl.dsp.window.move`, `hl.dsp.window.float`, `hl.dsp.window.pin`, `hl.dsp.window.kill`。
- **UI 消费者**：主要集中在工作区组件（`bar/components/workspaces/*`）、`drawers/ContentWindow.qml`、`overlays/RegionClients.qml`、`windowinfo/*`、`components/misc/CustomShortcut.qml`。
- **移动端语义映射**：
  - 免 Root 模式：固定 1 个 Monitor + 1~N 个虚拟桌面分页（桌面卡片/App 分组），`activeToplevel` / `windowinfo` 降级为空。
  - Shizuku / Root 增强模式：可尝试映射为 Android Freeform 自由窗口（`am start --windowingMode 5`）与真实任务栈。

### Linux 路径硬编码（`/proc`, `/sys`, `/etc`, `/usr`）
- `/proc/cpuinfo`, `/proc/stat`, `/proc/meminfo`, `/proc/net/dev`：分别在 `cpu.cpp`, `memory.cpp`, `networkusage.cpp`（注意：Android 普通 App 对 `/proc/stat` 和部分 `/proc/net/dev` 有 SELinux 限制，建议走 Android `ActivityManager.MemoryInfo` / `TrafficStats` / Shizuku）。
- `/sys/class/block/`, `/sys/dev/block/%1:%2`, `/sys/class/drm`：`storage.cpp`, `gpu.cpp` -> Android 改用 `StatFs` 与裁剪 GPU 模块。
- `/etc/os-release`, `/proc/sys/kernel/*`, `/proc/uptime`, `/sys/class/dmi/id/*`：`utils/SysInfo.qml` -> Android 改用 `Build.MODEL` / `Build.VERSION.RELEASE` / `SystemClock.elapsedRealtime()`。
- `/usr/share/X11/xkb/rules/base.lst`：`services/Hypr.qml` -> Stub。
- `/tmp/hypr/`：`plugin/src/Caelestia/Services/hyprextras.cpp` -> 禁用或映射 `$TMPDIR`。

### D-Bus 耦合（极低）
仅 `plugin/src/Caelestia/Services/sessionmanager.cpp` 使用 `Qt::DBus` 调用 `org.freedesktop.login1`（关机/重启/休眠/锁屏监听）。Android 侧直接移除 `Qt::DBus` 依赖并 Stub `SessionManager`。

---

## 6. 第一阶段 MVP 最小可行 Shim 清单（跑通 `Background` + `Drawers` + `Bar`）

要以最小代价在 Android 上渲染出第一帧原版 Caelestia 界面，只需要完成以下 4 块：

1. **构建骨架（Qt 6.10+ for Android ARM64）**
   - 编译 A/B 级 C++ 子模块：`Blobs`, `Shaders`, `State`, `Settings`, `Config`, `I18n`, `Models`, `Scheme`（先用内置 JSON/固定色板替换 `caelestia-lib`）, `Components`（剔除 2 个截图文件）, `Caelestia`（剔除 `qalculator.cpp`）。
   - 剔除 `Qt::DBus`, `libpipewire-0.3`, `aubio`, `libcava`, `lm-sensors`, `libqalculate`。
   - 接入 `M3Shapes` 源码与内置字体 `GoogleSansFlex`、`Material Symbols`、`Rubik`。
2. **`Quickshell` P0 Shim 模块**
   - 实现 `ShellRoot`, `PanelWindow`（映射到全屏根 `Item` 分层）, `FloatingWindow`, `ScriptModel`, `Singleton`, `Variants`, `Scope`, `ShellScreen`, `QsWindow`, `PersistentProperties`, `LazyLoader`, `Region`（空 Stub）。
   - 实现 `Quickshell.{iconPath, execDetached, env, shellDir, shellPath, screens, clipboardText}`。
   - 实现 `Quickshell.Widgets`: `IconImage`, `ClippingWrapperRectangle`, `WrapperMouseArea`。
   - 实现 `Quickshell.Wayland`: `WlrLayer`, `WlrKeyboardFocus`, `ExclusionMode` 枚举 + `ScreencopyView`/`WlSessionLock`/`Idle*` 空 Stub。
   - 实现 `Quickshell.Io`: `FileView`, `IpcHandler`, `Process`（含 `StdioCollector`, `SplitParser`，先内置命令路由与空响应）。
   - 实现 `Quickshell.Hyprland` 与 `Services`（`Audio`/`Brightness`/`Nmcli`/`Notifs`/`Players`/`VPN`/`UPower`/`Bluetooth`）的最小 Mock/Stub。
3. **Android 宿主 Activity**
   - 声明 `android.intent.category.HOME`（可先保留普通 Launcher 入口便于开发期切换）。
   - 全屏沉浸式 `EdgeToEdge` 显示，正确传递屏幕物理像素与 `devicePixelRatio`（`ShellScreen`），并映射返回键/边缘手势到 Drawer 开关。
4. **验证闭环**
   - 点亮 `Background`（`WallpaperImpl` + `DesktopClock` + `blob` shader 背景）。
   - 点亮 `Drawers` + `Bar`（渲染状态栏、图标、字体与 Material 3 色板动效）。
   - 在此基础上依次替换真实 JNI 数据源：`PackageManager`（Launcher）-> `BatteryManager`（电量）-> `ConnectivityManager`（网络）-> `AudioManager` & `Brightness`（控制中心）-> `NotificationListenerService` & `MediaSession`（通知与媒体）。

---

## 7. 第三方核心依赖补充审计（`caelestia-lib` 与 `m3shapes`）

### `m3shapes`（`third_party/m3shapes`）
- **依赖**：仅 `Qt6::Core`, `Qt6::Quick`, `Qt6::Qml`, `Qt6::ShaderTools`。
- **Shader**：`src/shaders/smoothshape.{vert,frag}` 通过 `qt_add_shaders` 编译为 `.qsb`。
- **Android 结论**：**A 级 — 零修改直接交叉编译**，可作为 `add_subdirectory` 直接挂入 Android 工程。

### `caelestia-lib`（`third_party/caelestia-lib`）
顶层仅要求 `Qt6 >= 6.7`（`Core`, `Gui`, `Network`, `Sql`, 可选 `Qml`），各子模块 Android 可移植性差异明显：

| 子模块 | 外部依赖 | Android 结论 |
| :--- | :--- | :--- |
| `src/utils` | 仅 `Qt::Core/Network/Sql` | **A - 直接编译**（含 `filewatcher`, `cache`, `process`, `components`） |
| `src/config` | 仅 `Qt::Core` + `caelestia-utils` | **A - 直接编译** |
| `src/ipc` | `Qt::Core` / 可选 `Qt::Qml` | **A - 直接编译**（或用进程内总线替代） |
| `src/scheme` | `m3colours::m3colours` + `caelestia-media` | **B - 裁剪/替换**：剔除 `caelestia-media` 视频依赖，保留静态内置配色或接 `material-color-utilities` |
| `src/wallpaper` | `caelestia-media` + `caelestia-scheme` + `caelestia-theme` | **B - 裁剪/替换**：改接 Android `WallpaperManager` / 图片壁纸 |
| `src/record` | 仅 Qt（运行时调外部录屏命令） | **C - Stub 替换**：Android 走 `MediaProjection` |
| `src/dots` | `tomlplusplus` | **C - 裁剪**：Android 无需 dotfiles 管理 |
| `src/media` | **FFmpeg**（`libavcodec`, `libavformat`, `libavutil`, `libswscale`） | **C - 裁剪/替换**：Android 改用 `QImage`/`QtMultimedia` 或后续编 FFmpeg ARM64 |
| `src/packages` | **`libalpm`**（Arch Linux） | **C - 裁剪**：Android 无需 |
| `src/screenshot` | **`Qt6::WaylandClient` + `wayland-client` + `wayland-protocols>=1.37`** | **C - 裁剪**：Android 走 `MediaProjection` / `PixelCopy` |

