import QtQuick
import Quickshell

QtObject {
    id: root
    property bool enabled: false
    property bool discovering: false
    property string name: "Android Bluetooth"
    property var devices: ScriptModel { values: [] }
}
