pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property real total: Quickshell.bridge ? Quickshell.bridge.memTotalMb : 0.0
    readonly property real used: Quickshell.bridge ? Quickshell.bridge.memUsedMb : 0.0
    readonly property real free: Math.max(0.0, total - used)
    readonly property real percentage: total > 0 ? used / total : 0.0
}
