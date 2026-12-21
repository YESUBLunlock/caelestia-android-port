pragma Singleton
import QtQuick

QtObject {
    property var lines: []
    property int currentIndex: -1
    property bool loading: false
    property bool available: false
}
