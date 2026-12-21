import QtQuick

QtObject {
    id: root
    property string text: ""
    property string icon: ""
    property bool enabled: true
    property bool isSeparator: false
    property bool hasChildren: false
    function triggered() {}
}
