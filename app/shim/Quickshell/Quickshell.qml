pragma Singleton
import QtQuick

QtObject {
    id: root

    property var compositor: null
    property var bridge: null

    readonly property string shellDir: "qrc:/upstream"
    readonly property var screens: [defaultScreen]
    property string clipboardText: ""

    readonly property ShellScreen defaultScreen: ShellScreen {
        name: "android-primary"
        width: Screen.width
        height: Screen.height
        devicePixelRatio: Screen.devicePixelRatio
    }

    function shellPath(relativePath) {
        if (!relativePath)
            return shellDir;
        if (relativePath.startsWith("/"))
            return shellDir + relativePath;
        return shellDir + "/" + relativePath;
    }

    function iconPath(name, fallback) {
        if (!name)
            return fallback ? iconPath(fallback, "") : "";
        if (name.startsWith("image://") || name.startsWith("qrc:/") || name.startsWith("file://"))
            return name;
        return "image://appicon/" + name;
    }

    function env(key) {
        if (key === "HOME")
            return "/data/user/0/dev.caelestia.android/files";
        if (key === "XDG_CONFIG_HOME")
            return "/data/user/0/dev.caelestia.android/files/config";
        if (key === "XDG_CACHE_HOME")
            return "/data/user/0/dev.caelestia.android/cache";
        if (key === "XDG_DATA_HOME")
            return "/data/user/0/dev.caelestia.android/files/data";
        if (key === "XDG_STATE_HOME")
            return "/data/user/0/dev.caelestia.android/files/state";
        return "";
    }

    function execDetached(command) {
        if (!bridge)
            return;
        if (Array.isArray(command)) {
            bridge.execShimmedCommand(command);
        } else if (typeof command === "string") {
            bridge.execShimmedCommand(command.split(" "));
        }
    }
}
