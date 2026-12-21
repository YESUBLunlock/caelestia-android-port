import QtQuick

QtObject {
    property bool keepOnReload: true
    property bool actionsSupported: true
    property bool bodyMarkupSupported: true
    property bool bodyImagesSupported: true
    property bool imageSupported: true
    property bool persistenceSupported: true
    property var trackedNotifications: []
    signal notification(var notification)
}
