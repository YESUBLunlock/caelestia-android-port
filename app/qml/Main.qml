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

    // Unified single-Activity layer compositor simulating Wayland wlr-layer-shell
    Item {
        id: layerCompositor
        anchors.fill: parent

        Item { id: layerBackground; anchors.fill: parent; z: 0 }
        Item { id: layerBottom;     anchors.fill: parent; z: 10 }
        Item { id: layerTop;        anchors.fill: parent; z: 20 }
        Item { id: layerOverlay;    anchors.fill: parent; z: 30 }

        function attachItem(item, layerValue) {
            if (!item)
                return;
            if (layerValue === 0)
                item.parent = layerBackground;
            else if (layerValue === 1)
                item.parent = layerBottom;
            else if (layerValue === 3)
                item.parent = layerOverlay;
            else
                item.parent = layerTop;
            item.x = 0;
            item.y = 0;
            item.width = Qt.binding(function() { return layerCompositor.width; });
            item.height = Qt.binding(function() { return layerCompositor.height; });
        }

        function attachPanel(panel, layerValue) {
            attachItem(panel, layerValue);
        }
    }

    Component.onCompleted: {
        Quickshell.compositor = layerCompositor;
        Quickshell.bridge = AndroidBridge;
        AndroidBridge.registerCompositor(layerCompositor);
    }

    MvpShell {
        anchors.fill: parent
    }
}
