pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root
    readonly property bool onBattery: Quickshell.bridge ? !Quickshell.bridge.batteryCharging : true
    readonly property QtObject displayDevice: QtObject {
        readonly property real percentage: Quickshell.bridge ? (Quickshell.bridge.batteryPercent / 100.0) : 0.85
        readonly property int state: (Quickshell.bridge && Quickshell.bridge.batteryCharging)
            ? UPowerDeviceState.Charging
            : UPowerDeviceState.Discharging
        readonly property bool isLaptopBattery: true
        readonly property real timeToEmpty: 0
        readonly property real timeToFull: 0
        readonly property real changeRate: 0
    }
}
