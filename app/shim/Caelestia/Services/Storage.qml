pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property real totalGb: Quickshell.bridge ? Quickshell.bridge.storageTotalGb : 0.0
    readonly property real usedGb: Quickshell.bridge ? Quickshell.bridge.storageUsedGb : 0.0
    readonly property real percentage: totalGb > 0 ? usedGb / totalGb : 0.0
    readonly property var disks: totalGb > 0 ? [{ mountPoint: "/data", total: totalGb, used: usedGb, percentage: percentage }] : []
}
