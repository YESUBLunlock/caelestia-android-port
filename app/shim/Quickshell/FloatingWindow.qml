import QtQuick

Item {
    id: root
    property var screen: Quickshell.defaultScreen
    property color color: "transparent"
    property string title: ""
    property int implicitWidth: 640
    property int implicitHeight: 480
    property Item contentItem: root
}
