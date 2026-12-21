pragma Singleton
import QtQuick

QtObject {
    id: root

    property var applications: ScriptModel {
        values: {
            if (!Quickshell.bridge || !Quickshell.bridge.installedApps)
                return [];
            return Quickshell.bridge.installedApps;
        }
    }

    function heuristicLookup(name) {
        if (!name || !Quickshell.bridge)
            return null;
        const q = name.toLowerCase();
        const apps = Quickshell.bridge.installedApps;
        for (let i = 0; i < apps.length; ++i) {
            const a = apps[i];
            if ((a.packageName && a.packageName.toLowerCase().indexOf(q) >= 0) ||
                (a.label && a.label.toLowerCase().indexOf(q) >= 0)) {
                return a;
            }
        }
        return null;
    }
}
