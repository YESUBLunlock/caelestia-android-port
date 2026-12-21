import QtQuick

QtObject {
    id: root
    property bool locked: false
    property Component surface: null
    signal lockedChanged()
}
