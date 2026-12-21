pragma Singleton
import QtQuick

QtObject {
    property bool running: false
    property bool paused: false
    property int elapsed: 0
    function start() {}
    function stop() {}
    function pause() {}
}
