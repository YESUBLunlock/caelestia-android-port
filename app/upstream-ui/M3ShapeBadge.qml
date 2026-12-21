import QtQuick
import M3Shapes

Item {
    id: root

    property color color: "#A7C8FF"
    property int shapeKind: 0 // 0: Cookie12, 1: SoftBurst, 2: Flower, 3: Sunny
    property bool spin: true
    property real spinDuration: 18000

    MaterialShape {
        anchors.fill: parent
        color: root.color
        shape: root.shapeKind === 1 ? MaterialShape.SoftBurst
             : root.shapeKind === 2 ? MaterialShape.Flower
             : root.shapeKind === 3 ? MaterialShape.Sunny
             : MaterialShape.Cookie12Sided

        NumberAnimation on rotation {
            running: root.spin
            from: 0
            to: 360
            duration: root.spinDuration
            loops: Animation.Infinite
        }
    }
}
