import QtQuick

QtObject {
    id: root
    property int timeout: 300
    property bool isIdle: false
    property bool enabled: true
    property bool respectInhibitors: true
}
