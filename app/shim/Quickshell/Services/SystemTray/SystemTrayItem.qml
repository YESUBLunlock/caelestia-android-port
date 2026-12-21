import QtQuick

QtObject {
    property string id: ""
    property string title: ""
    property string icon: ""
    property int status: Status.Active
    property bool hasMenu: false
    property var menu: null
    function activate() {}
    function secondaryActivate() {}
    function display(window, x, y) {}
}
