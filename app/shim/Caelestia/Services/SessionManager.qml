pragma Singleton
import QtQuick

QtObject {
    property bool locked: false
    property bool sleeping: false
    signal lockRequested()
    signal unlockRequested()
    signal aboutToSleep()
    signal wokeUp()
    function lock() { locked = true; lockRequested(); }
    function unlock() { locked = false; unlockRequested(); }
    function setLocked(v) { locked = v; }
}
