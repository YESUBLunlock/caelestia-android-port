import QtQuick
import Quickshell

QtObject {
    id: root
    property int id: 1
    property string name: "1"
    property bool active: true
    property bool focused: true
    property bool urgent: false
    property var toplevels: ScriptModel { values: [] }
}
