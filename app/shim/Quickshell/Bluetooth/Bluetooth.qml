pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root
    property BluetoothAdapter defaultAdapter: BluetoothAdapter {}
    property var devices: ScriptModel { values: [] }
}
