import QtQuick
import Caelestia.Blobs
import Caelestia.Scheme

Item {
    id: root

    property real borderThickness: 8
    property real borderRounding: 28
    property real smoothing: 26
    property color surfaceColor: Colours.tPalette.surface

    property rect topBarRect: Qt.rect(width * 0.08, 18, width * 0.84, 48)
    property bool controlOpen: false
    property rect controlRect: Qt.rect(width * 0.04, 72, width * 0.92, 340)
    property bool launcherOpen: false
    property rect launcherRect: Qt.rect(width * 0.03, height - 470, width * 0.94, 460)
    property rect dockRect: Qt.rect(width * 0.24, height - 56, width * 0.52, 42)

    BlobGroup {
        id: blobGroup
        color: root.surfaceColor
        smoothing: root.smoothing
        cornerFill: true
    }

    // Screen-edge rounded bezel merged organically with panels via SDF
    BlobInvertedRect {
        anchors.fill: parent
        anchors.margins: -48
        group: blobGroup
        radius: root.borderRounding
        borderLeft: root.borderThickness - anchors.margins
        borderRight: root.borderThickness - anchors.margins
        borderTop: root.borderThickness - anchors.margins
        borderBottom: root.borderThickness - anchors.margins
    }

    // Top status pill blob
    BlobRect {
        group: blobGroup
        x: root.topBarRect.x
        y: root.topBarRect.y
        width: root.topBarRect.width
        height: root.topBarRect.height
        radius: Math.min(24, height / 2)
        stiffness: 220
        damping: 18
        deformScale: 0.0005
    }

    // Bottom dock pill blob
    BlobRect {
        group: blobGroup
        x: root.dockRect.x
        y: root.dockRect.y
        width: root.dockRect.width
        height: root.dockRect.height
        radius: Math.min(22, height / 2)
        stiffness: 210
        damping: 17
        deformScale: 0.0005
    }

    // Expanding control center blob
    BlobRect {
        group: blobGroup
        x: root.controlRect.x
        y: root.controlOpen ? root.controlRect.y : (-root.controlRect.height - 96)
        width: root.controlRect.width
        height: root.controlRect.height
        radius: 28
        stiffness: 210
        damping: 17
        deformScale: 0.00045

        Behavior on y {
            SpringAnimation { spring: 3.4; damping: 0.34; epsilon: 0.25 }
        }
    }

    // Expanding app launcher blob
    BlobRect {
        group: blobGroup
        x: root.launcherRect.x
        y: root.launcherOpen ? root.launcherRect.y : (root.height + 96)
        width: root.launcherRect.width
        height: root.launcherRect.height
        radius: 30
        stiffness: 210
        damping: 17
        deformScale: 0.00045

        Behavior on y {
            SpringAnimation { spring: 3.4; damping: 0.34; epsilon: 0.25 }
        }
    }
}
