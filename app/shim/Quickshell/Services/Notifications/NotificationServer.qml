import QtQuick
import Quickshell

QtObject {
    property bool keepOnReload: true
    property bool actionsSupported: true
    property bool bodyMarkupSupported: true
    property bool bodyImagesSupported: true
    property bool imageSupported: true
    property bool persistenceSupported: true
    property var trackedNotifications: Quickshell.bridge ? Quickshell.bridge.notifications : []
    signal notification(var notification)
}
