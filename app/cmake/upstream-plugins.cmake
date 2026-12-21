# Android-safe upstream C++ QML modules (zero FFmpeg / Wayland / libalpm / DBus / PipeWire / libqalculate)

set(UPSTREAM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../upstream-shell")
set(CAELESTIA_LIB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../third_party/caelestia-lib")

if(NOT EXISTS "${UPSTREAM_DIR}/plugin/src/Caelestia/CMakeLists.txt")
    message(FATAL_ERROR "Missing upstream-shell at ${UPSTREAM_DIR}")
endif()
if(NOT EXISTS "${CAELESTIA_LIB_DIR}/src/utils/CMakeLists.txt")
    message(FATAL_ERROR "Missing caelestia-lib at ${CAELESTIA_LIB_DIR}")
endif()

# Extra Qt6 components required by caelestia-lib (utils/config) and caelestia-util
find_package(Qt6 6.10 REQUIRED COMPONENTS Network Sql Multimedia)

# NDK r27 libc++ workaround: std::optional<QJsonObject>::value_or({}) fails template deduction
file(READ "${CAELESTIA_LIB_DIR}/src/config/config.cpp" CAELESTIA_LIB_CONFIG_CPP)
string(REPLACE "value_or({})" "value_or(QJsonObject{})" CAELESTIA_LIB_CONFIG_CPP "${CAELESTIA_LIB_CONFIG_CPP}")
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/patched/caelestia_lib_config.cpp" "${CAELESTIA_LIB_CONFIG_CPP}")

# 1. Slim Android build of caelestia::caelestia (only pure-Qt src/utils and src/config)
add_library(caelestia-android-lib STATIC
    "${CAELESTIA_LIB_DIR}/src/utils/cache.cpp"
    "${CAELESTIA_LIB_DIR}/src/utils/cacheworker.cpp"
    "${CAELESTIA_LIB_DIR}/src/utils/components.cpp"
    "${CAELESTIA_LIB_DIR}/src/utils/filewatcher.cpp"
    "${CAELESTIA_LIB_DIR}/src/utils/hypr.cpp"
    "${CAELESTIA_LIB_DIR}/src/utils/process.cpp"
    "${CAELESTIA_LIB_DIR}/include/caelestia/utils/filewatcher.hpp"
    "${CAELESTIA_LIB_DIR}/src/config/apps.cpp"
    "${CMAKE_CURRENT_BINARY_DIR}/patched/caelestia_lib_config.cpp"
    "${CAELESTIA_LIB_DIR}/src/config/paths.cpp"
    "${CAELESTIA_LIB_DIR}/src/config/scheme.cpp"
    "${CAELESTIA_LIB_DIR}/src/config/theme.cpp"
)
add_library(caelestia::caelestia ALIAS caelestia-android-lib)
target_include_directories(caelestia-android-lib PUBLIC
    "${CAELESTIA_LIB_DIR}/include"
)
target_include_directories(caelestia-android-lib PRIVATE
    "${CAELESTIA_LIB_DIR}/src/utils"
    "${CAELESTIA_LIB_DIR}/src/config"
)
target_link_libraries(caelestia-android-lib PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Network
    Qt6::Sql
)

# 2. Upstream minimal PCH + caelestia-util
add_library(caelestia-pch INTERFACE)
target_precompile_headers(caelestia-pch INTERFACE
    <qobject.h>
    <qqmlintegration.h>
    <qstring.h>
    <qqmlengine.h>
    <qloggingcategory.h>
    <qvariant.h>
    <qtimer.h>
    <qdir.h>
    <qlist.h>
    <qstringlist.h>
    <qpointer.h>
)

add_library(caelestia-util STATIC
    "${UPSTREAM_DIR}/plugin/src/util/i18n.cpp"
    "${UPSTREAM_DIR}/plugin/src/util/mediatypes.cpp"
    "${UPSTREAM_DIR}/plugin/src/util/metaenum.cpp"
    "${UPSTREAM_DIR}/plugin/src/util/refgated.cpp"
)
set(CAELESTIA_UTIL_INC "${CMAKE_CURRENT_BINARY_DIR}/caelestia-inc/util")
file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/caelestia-inc")
file(CREATE_LINK "${UPSTREAM_DIR}/plugin/src/util" "${CAELESTIA_UTIL_INC}" SYMBOLIC)
target_include_directories(caelestia-util PUBLIC "${CMAKE_CURRENT_BINARY_DIR}/caelestia-inc")
target_link_libraries(caelestia-util PUBLIC Qt6::Core Qt6::Gui Qt6::Multimedia)

# Node macros expand to Q_OBJECT; ensure AUTOMOC sees them
list(APPEND CMAKE_AUTOMOC_MACRO_NAMES
    SETTINGS_NODE SETTINGS_NODE_NO_CTOR SETTINGS_LIST_TYPE SETTINGS_SINGLETON_DECL
    CONFIG_NODE CONFIG_NODE_NO_CTOR CONFIG_LIST_TYPE
    STATE_NODE_NO_CTOR
)

# Helper: mirror upstream include/<prefix> -> source dir without modifying upstream
function(caelestia_expose_prefix target prefix src_dir)
    set(inc_root "${CMAKE_CURRENT_BINARY_DIR}/caelestia-inc")
    file(MAKE_DIRECTORY "${inc_root}")
    file(CREATE_LINK "${src_dir}" "${inc_root}/${prefix}" SYMBOLIC)
    target_include_directories(${target} PUBLIC "${inc_root}")
endfunction()

# 3. Caelestia (caelestia-core; Qalculator stubbed to avoid libqalculate)
qt_add_qml_module(caelestia-core
    URI Caelestia
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/cutils.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/cutils.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/qalculator.hpp"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/qalculator_stub.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/requests.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/requests.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/toaster.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/toaster.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/circularbuffer.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/circularbuffer.hpp"
)
caelestia_expose_prefix(caelestia-core core "${UPSTREAM_DIR}/plugin/src/Caelestia")
target_include_directories(caelestia-core PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia")
target_compile_definitions(caelestia-core PRIVATE CAELESTIA_VERSION="android-0.1.0")
target_link_libraries(caelestia-core PUBLIC
    caelestia-util
    caelestia-pch
    Qt6::Core
    Qt6::Qml
    Qt6::Gui
    Qt6::Quick
    Qt6::Concurrent
)

# 4. Caelestia.Blobs (pure Qt::Quick + GLSL 300es)
qt_add_qml_module(caelestia-blobs
    URI Caelestia.Blobs
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobgroup.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobgroup.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobshape.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobshape.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobrect.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobrect.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobinvertedrect.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobinvertedrect.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobmaterial.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/blobmaterial.hpp"
)
target_include_directories(caelestia-blobs PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs")
target_link_libraries(caelestia-blobs PRIVATE caelestia-pch Qt6::Core Qt6::Qml Qt6::Quick)
qt_add_shaders(caelestia-blobs "blob_shaders"
    BATCHABLE OPTIMIZED NOHLSL NOMSL
    GLSL "300es,330"
    PREFIX "/"
    BASE "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs"
    FILES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/shaders/blob.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Blobs/shaders/blob.vert"
)

# 5. Caelestia.Settings (depends only on caelestia-util + caelestia::caelestia)
qt_add_qml_module(caelestia-settings
    URI Caelestia.Settings
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/common.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/common.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/schema.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/schema.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/codecs.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/codecs.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/quarantine.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/quarantine.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/node.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/node.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/objectnode.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/objectnode.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/listnode.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/listnode.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/rootnode.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/rootnode.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/settingsfile.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/settingsfile.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/changebatcher.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings/changebatcher.hpp"
)
caelestia_expose_prefix(caelestia-settings settings "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings")
target_include_directories(caelestia-settings PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/Settings")
target_link_libraries(caelestia-settings PUBLIC
    caelestia-util
    caelestia::caelestia
    caelestia-pch
    Qt6::Core
    Qt6::Qml
)

# 6. Caelestia.State
qt_add_qml_module(caelestia-state
    URI Caelestia.State
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/State/common.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/State/common.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/State/rootnodes.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/State/rootnodes.hpp"
    DEPENDENCIES
        Caelestia.Settings
)
caelestia_expose_prefix(caelestia-state state "${UPSTREAM_DIR}/plugin/src/Caelestia/State")
target_include_directories(caelestia-state PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/State")
target_link_libraries(caelestia-state PUBLIC caelestia-settings caelestia-pch Qt6::Core Qt6::Qml)

# 7. Caelestia.Config
qt_add_qml_module(caelestia-config
    URI Caelestia.Config
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/common.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/common.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/rootnodes.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/rootnodes.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/configattached.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/configattached.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/appearanceconfig.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/appearanceconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/borderconfig.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/borderconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/font.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/font.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/fontbuilder.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/fontbuilder.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/tokensattached.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/tokensattached.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/anim.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/anim.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/libconfig.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/libconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/enums.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/backgroundconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/barconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/dashboardconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/generalconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/launcherconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/lockconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/nexusconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/notifsconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/osdconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/serviceconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/sessionconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/sidebarconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/userpaths.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/utilitiesconfig.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Config/tokens.hpp"
    DEPENDENCIES
        Caelestia.Settings
)
caelestia_expose_prefix(caelestia-config config "${UPSTREAM_DIR}/plugin/src/Caelestia/Config")
target_include_directories(caelestia-config PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/Config")
target_link_libraries(caelestia-config PUBLIC
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    caelestia-util
    caelestia-core
    caelestia-settings
    caelestia::caelestia
    caelestia-pch
)

# 8. Caelestia.I18n
set_source_files_properties(
    "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/Tr.qml"
    PROPERTIES
        QT_QML_SINGLETON_TYPE TRUE
        QT_RESOURCE_ALIAS "Tr.qml"
)
set_source_files_properties(
    "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/Units.qml"
    PROPERTIES
        QT_QML_SINGLETON_TYPE TRUE
        QT_RESOURCE_ALIAS "Units.qml"
)
qt_add_qml_module(caelestia-i18n
    URI Caelestia.I18n
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/translator.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/translator.hpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/pluralrules.cpp"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/pluralrules.hpp"
    QML_FILES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/Tr.qml"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n/Units.qml"
    DEPENDENCIES
        Caelestia
        Caelestia.Config
)
caelestia_expose_prefix(caelestia-i18n i18n "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n")
target_include_directories(caelestia-i18n PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/I18n")
target_link_libraries(caelestia-i18n PRIVATE caelestia-util caelestia-config caelestia-pch Qt6::Core Qt6::Qml)

# 9. Caelestia.Shaders (30 GLSL 300es shaders)
qt_add_qml_module(caelestia-shaders
    URI Caelestia.Shaders
    VERSION 1.0
    STATIC
    SOURCES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/shaders.hpp"
)
target_include_directories(caelestia-shaders PRIVATE "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders")
target_link_libraries(caelestia-shaders PRIVATE caelestia-pch Qt6::Core Qt6::Qml Qt6::Gui caelestia-config)
qt_add_shaders(caelestia-shaders "caelestia_shaders"
    BATCHABLE OPTIMIZED NOHLSL NOMSL
    GLSL "300es,330"
    PREFIX "/shaders"
    BASE "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders"
    FILES
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/passthrough.vert"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/crossfade.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/chromatic-bloom.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/colour-distance.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/crosshatch.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/crosswarp.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/directional.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/directional-wipe.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/fade-colour.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/glitch.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/glitch-displace.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/heat-melt.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/ink-splash.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/inkwell-drop.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/iris.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/morph.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/parametric-glitch.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/perlin.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/pixelate.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/pixelfade-wave.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/plasma-flow.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/polka-dots-curtain.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/puzzle-right.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/random-squares.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/smoke.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/soft-warp-fade.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/voronoi-shatter.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/zoom-blur-pull.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/superellipse.frag"
        "${UPSTREAM_DIR}/plugin/src/Caelestia/Shaders/occluder.frag"
)

set(CAELESTIA_UPSTREAM_PLUGIN_TARGETS
    caelestia-coreplugin
    caelestia-blobsplugin
    caelestia-settingsplugin
    caelestia-stateplugin
    caelestia-configplugin
    caelestia-i18nplugin
    caelestia-shadersplugin
)
