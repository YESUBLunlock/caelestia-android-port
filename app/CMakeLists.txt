cmake_minimum_required(VERSION 3.25)

project(caelestia-android VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

option(CAELESTIA_BUILD_UPSTREAM_PLUGINS "Build upstream A/B C++ QML plugins (excludes DBus and Services)" OFF)
option(CAELESTIA_BUILD_M3SHAPES "Build vendored M3Shapes QML module" ON)

find_package(Qt6 6.10 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 ShaderTools Concurrent)

qt_standard_project_setup(REQUIRES 6.10)

set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")

# Optional M3Shapes (100% pure Qt6/QML + ShaderTools, Android A-grade)
if(CAELESTIA_BUILD_M3SHAPES AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/../third_party/m3shapes/CMakeLists.txt")
    add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../third_party/m3shapes" "${CMAKE_BINARY_DIR}/m3shapes")
endif()

# Native C++ + QML module for Quickshell.Wayland (QML_ATTACHED WlrLayershell.* + Q_ENUM_NS WlrLayer/WlrKeyboardFocus/ExclusionMode)
qt_add_qml_module(quickshell-wayland
    URI Quickshell.Wayland
    VERSION 1.0
    STATIC
    SOURCES
        src/wlrlayershell.hpp
        src/wlrlayershell.cpp
    QML_FILES
        shim/Quickshell/Wayland/ScreencopyView.qml
        shim/Quickshell/Wayland/WlSessionLock.qml
        shim/Quickshell/Wayland/WlSessionLockSurface.qml
        shim/Quickshell/Wayland/IdleInhibitor.qml
        shim/Quickshell/Wayland/IdleMonitor.qml
        shim/Quickshell/Wayland/Region.qml
)
target_include_directories(quickshell-wayland PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
target_link_libraries(quickshell-wayland PRIVATE Qt6::Core Qt6::Qml Qt6::Quick)

# Native C++ + QML module for Quickshell core (provides real C++ PanelWindow with bool anchors)
set_source_files_properties(
    shim/Quickshell/Quickshell.qml
    shim/Quickshell/DesktopEntries.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)
qt_add_qml_module(quickshell-core
    URI Quickshell
    VERSION 1.0
    STATIC
    SOURCES
        src/panelwindow.hpp
        src/panelwindow.cpp
    QML_FILES
        shim/Quickshell/Quickshell.qml
        shim/Quickshell/DesktopEntries.qml
        shim/Quickshell/ShellRoot.qml
        shim/Quickshell/FloatingWindow.qml
        shim/Quickshell/Scope.qml
        shim/Quickshell/Singleton.qml
        shim/Quickshell/Variants.qml
        shim/Quickshell/LazyLoader.qml
        shim/Quickshell/ScriptModel.qml
        shim/Quickshell/ShellScreen.qml
        shim/Quickshell/QsWindow.qml
        shim/Quickshell/PersistentProperties.qml
        shim/Quickshell/Region.qml
        shim/Quickshell/SystemClock.qml
        shim/Quickshell/DesktopEntry.qml
        shim/Quickshell/CustomShortcut.qml
        shim/Quickshell/QsMenuOpener.qml
        shim/Quickshell/QsMenuEntry.qml
    DEPENDENCIES
        Quickshell.Wayland
)
target_include_directories(quickshell-core PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
target_link_libraries(quickshell-core PRIVATE Qt6::Core Qt6::Qml Qt6::Quick quickshell-wayland)

# Main application executable (Android APK shared lib via qt_add_executable on Android)
qt_add_executable(caelestia-android
    src/main.cpp
    src/androidbridge.hpp
    src/androidbridge.cpp
)

qt_add_qml_module(caelestia-android
    URI CaelestiaAndroid
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/MvpShell.qml
)

# Bundle pure-QML Shim submodules (Quickshell root & Quickshell.Wayland are built natively above)
file(GLOB_RECURSE SHIM_FILES
    RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
    CONFIGURE_DEPENDS
    shim/*
)
list(FILTER SHIM_FILES EXCLUDE REGEX "^shim/Quickshell/Wayland/")
list(FILTER SHIM_FILES EXCLUDE REGEX "^shim/Quickshell/[^/]+$")
qt_add_resources(caelestia-android "quickshell_shim"
    PREFIX "/caelestia"
    FILES ${SHIM_FILES}
)

# Bundle upstream GoogleSansFlex font and default wallpaper when available
set(UPSTREAM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../upstream-shell")
if(EXISTS "${UPSTREAM_DIR}/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    qt_add_resources(caelestia-android "upstream_assets"
        PREFIX "/upstream"
        BASE "${UPSTREAM_DIR}"
        FILES
            "${UPSTREAM_DIR}/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
            "${UPSTREAM_DIR}/assets/wallpaper.webp"
            "${UPSTREAM_DIR}/assets/logo.svg"
    )
endif()

target_link_libraries(caelestia-android PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Concurrent
    quickshell-core
    quickshell-coreplugin
    quickshell-waylandplugin
)

if(CAELESTIA_BUILD_M3SHAPES AND TARGET m3shapes)
    target_link_libraries(caelestia-android PRIVATE m3shapes)
    target_compile_definitions(caelestia-android PRIVATE CAELESTIA_WITH_M3SHAPES=1)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/upstream-ui/M3ShapeBadge.qml")
        qt_add_resources(caelestia-android "m3shapes_ui"
            PREFIX "/caelestia"
            FILES
                upstream-ui/M3ShapeBadge.qml
        )
    endif()
endif()

if(CAELESTIA_BUILD_UPSTREAM_PLUGINS)
    include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/upstream-plugins.cmake")
    target_link_libraries(caelestia-android PRIVATE
        ${CAELESTIA_UPSTREAM_PLUGIN_TARGETS}
    )
    target_compile_definitions(caelestia-android PRIVATE CAELESTIA_WITH_UPSTREAM_PLUGINS=1)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/upstream-ui/BlobsFrame.qml")
        qt_add_resources(caelestia-android "upstream_blobs_ui"
            PREFIX "/caelestia"
            FILES
                upstream-ui/BlobsFrame.qml
        )
    endif()
endif()

if(ANDROID)
    set_target_properties(caelestia-android PROPERTIES
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
        QT_ANDROID_TARGET_SDK_VERSION 35
        QT_ANDROID_MIN_SDK_VERSION 28
        QT_ANDROID_VERSION_NAME "0.1.0"
        QT_ANDROID_VERSION_CODE 1
        QT_ANDROID_ABIS "arm64-v8a"
    )
endif()

install(TARGETS caelestia-android
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
