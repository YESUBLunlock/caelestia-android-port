import QtQuick

QtObject {
    id: root
    property int id: 0
    property string name: "android-primary"
    property int width: Screen.width
    property int height: Screen.height
    property real scale: Screen.devicePixelRatio
    property bool focused: true
    property var activeWorkspace: HyprlandWorkspace {}
}
