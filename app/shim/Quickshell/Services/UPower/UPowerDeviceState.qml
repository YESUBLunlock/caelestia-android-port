pragma Singleton
import QtQuick

QtObject {
    readonly property int Unknown: 0
    readonly property int Charging: 1
    readonly property int Discharging: 2
    readonly property int Empty: 3
    readonly property int FullyCharged: 4
    readonly property int PendingCharge: 5
    readonly property int PendingDischarge: 6
}
