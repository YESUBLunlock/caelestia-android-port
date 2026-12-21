import QtQuick
import QtQuick.Window
import Quickshell

Window {
    id: rootWindow

    visible: true
    width: Screen.width
    height: Screen.height
    color: "#0E1117"
    title: "Caelestia Android"

    property bool bridgeReady: false

    // Unified single-Activity layer compositor simulating Wayland wlr-layer-shell
    Item {
        id: layerCompositor
        anchors.fill: parent
    }

    Component.onCompleted: {
        Quickshell.compositor = layerCompositor;
        Quickshell.bridge = AndroidBridge;
        AndroidBridge.registerCompositor(layerCompositor);
        rootWindow.bridgeReady = true;
    }

    Loader {
        anchors.fill: parent
        active: rootWindow.bridgeReady
        source: "MvpShell.qml"
    }
}
