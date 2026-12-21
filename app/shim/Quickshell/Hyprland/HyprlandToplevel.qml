import QtQuick

QtObject {
    id: root
    property string address: ""
    property string title: ""
    property string className: ""
    property bool activated: false
    property var workspace: null
    property var lastIpcObject: ({})
}
