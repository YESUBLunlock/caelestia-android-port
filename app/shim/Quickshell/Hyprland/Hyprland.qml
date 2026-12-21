pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root

    readonly property HyprlandMonitor focusedMonitor: HyprlandMonitor {}
    readonly property HyprlandWorkspace focusedWorkspace: focusedMonitor.activeWorkspace
    readonly property var activeToplevel: null
    readonly property var monitors: ScriptModel { values: [root.focusedMonitor] }
    readonly property var workspaces: ScriptModel { values: [root.focusedWorkspace] }
    readonly property var toplevels: ScriptModel { values: [] }

    signal rawEvent(var event)

    function monitorFor(screen) { return focusedMonitor; }
    function dispatch(command) {}
    function refreshWorkspaces() {}
    function refreshMonitors() {}
    function refreshToplevels() {}
}
