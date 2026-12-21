import QtQuick

QtObject {
    id: root
    property string id: ""
    property string name: ""
    property string genericName: ""
    property string comment: ""
    property string icon: ""
    property var categories: []
    property var keywords: []
    property var command: []
    property bool noDisplay: false
    property bool runInTerminal: false

    function execute() {
        if (Quickshell.bridge && id.length > 0)
            Quickshell.bridge.launchApp(id);
    }
}
