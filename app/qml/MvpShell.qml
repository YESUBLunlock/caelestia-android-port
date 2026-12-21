import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Caelestia.Scheme

ShellRoot {
    id: root

    property bool controlOpen: false
    property bool launcherOpen: false
    property string searchQuery: ""
    property string toastText: ""
    property int dragStartY: 0

    readonly property var filteredApps: {
        const list = AndroidBridge.installedApps || [];
        const q = searchQuery.trim().toLowerCase();
        if (!q)
            return list;
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const a = list[i];
            if ((a.label && a.label.toLowerCase().indexOf(q) >= 0) ||
                (a.packageName && a.packageName.toLowerCase().indexOf(q) >= 0)) {
                out.push(a);
            }
        }
        return out;
    }

    readonly property real memRatio: AndroidBridge.memTotalMb > 0
        ? Math.max(0, Math.min(1, AndroidBridge.memUsedMb / AndroidBridge.memTotalMb))
        : 0
    readonly property real storageRatio: AndroidBridge.storageTotalGb > 0
        ? Math.max(0, Math.min(1, AndroidBridge.storageUsedGb / AndroidBridge.storageTotalGb))
        : 0

    FontLoader {
        id: sansFlex
        source: "qrc:/upstream/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
    }

    readonly property string uiFont: sansFlex.status === FontLoader.Ready ? sansFlex.name : "sans-serif"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Timer {
        id: refreshTimer
        interval: 5000
        repeat: true
        running: true
        onTriggered: AndroidBridge.refreshStatus()
    }

    Timer {
        id: toastTimer
        interval: 2200
        onTriggered: root.toastText = ""
    }

    Connections {
        target: AndroidBridge
        function onToastRequested(title, message) {
            root.toastText = title + ": " + message;
            toastTimer.restart();
        }
    }

    Process {
        id: versionProbe
        command: ["caelestia", "--version"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: versionLabel.text = text.trim() || "caelestia-android-port"
        }
    }

    function openControl() {
        AndroidBridge.refreshStatus();
        launcherOpen = false;
        controlOpen = true;
    }

    function openLauncher() {
        AndroidBridge.refreshApps();
        controlOpen = false;
        launcherOpen = true;
    }

    function closeAll() {
        controlOpen = false;
        launcherOpen = false;
        searchQuery = "";
    }

    // ==================== BACKGROUND LAYER ====================
    PanelWindow {
        id: bgLayer
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "caelestia-background"
        color: Colours.palette.background
        surfaceFormat.opaque: false
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            anchors.fill: parent
            color: Colours.palette.background
        }

        Image {
            id: wallpaperImg
            anchors.fill: parent
            source: "qrc:/upstream/assets/wallpaper.webp"
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            scale: (root.controlOpen || root.launcherOpen) ? 1.05 : 1.0
            Behavior on scale {
                NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
            }
        }

        // Dynamic theme-tinted vignette
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(Colours.palette.background, 0.35) }
                GradientStop { position: 0.55; color: Qt.alpha(Colours.palette.background, 0.52) }
                GradientStop { position: 1.0; color: Qt.alpha(Colours.palette.background, 0.78) }
            }
        }

        // Dim veil when any drawer is open
        Rectangle {
            anchors.fill: parent
            color: Colours.palette.background
            opacity: (root.controlOpen || root.launcherOpen) ? 0.52 : 0.0
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }

        // Decorative M3Shape rotating emblem behind sculptural clock
        Loader {
            anchors.centerIn: clockColumn
            width: 248
            height: 248
            active: HasM3Shapes
            source: "qrc:/caelestia/upstream-ui/M3ShapeBadge.qml"
            opacity: 0.16
            onLoaded: {
                item.color = Qt.binding(function() { return Colours.palette.primary; });
                item.shapeKind = 1; // SoftBurst
                item.spinDuration = 36000;
            }
        }

        // Sculptural stacked Caelestia clock
        Column {
            id: clockColumn
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -42
            spacing: -14

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.date, "HH")
                color: Colours.palette.primary
                font.family: root.uiFont
                font.pixelSize: 112
                font.weight: Font.DemiBold
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.date, "mm")
                color: Colours.palette.onSurface
                font.family: root.uiFont
                font.pixelSize: 112
                font.weight: Font.Light
            }

            Item { width: 1; height: 26 }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.date, "MM/dd  dddd")
                color: Colours.palette.onSurfaceVariant
                font.family: root.uiFont
                font.pixelSize: 17
                font.weight: Font.Medium
            }

            Item { width: 1; height: 8 }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 26
                width: badgeRow.implicitWidth + 22
                radius: 13
                color: Qt.alpha(Colours.palette.surfaceContainer, 0.78)
                border.color: Qt.alpha(Colours.palette.outlineVariant, 0.55)
                border.width: 1

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        id: versionLabel
                        text: "caelestia-android"
                        color: Colours.palette.primary
                        font.family: root.uiFont
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                    Text {
                        text: "•  " + AndroidBridge.desktopMode.toUpperCase() + "  •  " + AndroidBridge.deviceModel
                        color: Colours.palette.onSurfaceVariant
                        font.family: root.uiFont
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    // ==================== TOP BAR + FLUID BLOBS LAYER ====================
    PanelWindow {
        id: barLayer
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "caelestia-bar"
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        // True upstream Caelestia.Blobs SDF layer (enabled automatically in upstream-plugins APK)
        Loader {
            id: blobsLoader
            anchors.fill: parent
            active: HasUpstreamPlugins
            source: "qrc:/caelestia/upstream-ui/BlobsFrame.qml"
            onLoaded: {
                item.surfaceColor = Qt.binding(function() { return Colours.tPalette.surface; });
                item.topBarRect = Qt.binding(function() {
                    return Qt.rect(topPill.x, topPill.y, topPill.width, topPill.height);
                });
                item.dockRect = Qt.binding(function() {
                    return Qt.rect(bottomDock.x, bottomDock.y, bottomDock.width, bottomDock.height);
                });
                item.controlOpen = Qt.binding(function() { return root.controlOpen; });
                item.controlRect = Qt.binding(function() {
                    return Qt.rect(controlPanel.x, 76, controlPanel.width, controlPanel.height);
                });
                item.launcherOpen = Qt.binding(function() { return root.launcherOpen; });
                item.launcherRect = Qt.binding(function() {
                    return Qt.rect(launcherPanel.x, barLayer.height - launcherPanel.height - 16, launcherPanel.width, launcherPanel.height);
                });
            }
        }

        // Swipe gestures on empty background area
        MouseArea {
            anchors.fill: parent
            enabled: !root.controlOpen && !root.launcherOpen
            onPressed: function(mouse) { root.dragStartY = mouse.y; }
            onReleased: function(mouse) {
                const dy = mouse.y - root.dragStartY;
                if (dy < -65)
                    root.openLauncher();
                else if (dy > 65)
                    root.openControl();
            }
        }

        // Click-outside catcher when a drawer is open
        MouseArea {
            anchors.fill: parent
            visible: root.controlOpen || root.launcherOpen
            onClicked: root.closeAll()
        }

        // Top Caelestia Status Pill
        Rectangle {
            id: topPill
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            height: 46
            width: Math.min(parent.width - 28, barRow.implicitWidth + 30)
            radius: 23
            color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.surface, 0.88)
            border.color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.outlineVariant, 0.55)
            border.width: HasUpstreamPlugins ? 0 : 1

            RowLayout {
                id: barRow
                anchors.centerIn: parent
                spacing: 12

                // Small M3Shape emblem in top bar
                Item {
                    Layout.preferredWidth: HasM3Shapes ? 20 : 0
                    Layout.preferredHeight: 20
                    visible: HasM3Shapes
                    Loader {
                        anchors.fill: parent
                        active: HasM3Shapes
                        source: "qrc:/caelestia/upstream-ui/M3ShapeBadge.qml"
                        onLoaded: {
                            item.color = Qt.binding(function() { return Colours.palette.primary; });
                            item.shapeKind = 0; // Cookie12
                            item.spinDuration = 22000;
                        }
                    }
                }

                Text {
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: Colours.palette.onSurface
                    font.family: root.uiFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Text {
                    text: AndroidBridge.networkType === "wifi" ? "WIFI"
                        : AndroidBridge.networkType === "cellular" ? "5G"
                        : AndroidBridge.networkType === "ethernet" ? "ETH"
                        : "OFF"
                    color: AndroidBridge.networkType === "none" ? Colours.palette.onSurfaceVariant : Colours.palette.success
                    font.family: root.uiFont
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Text {
                    text: AndroidBridge.mediaMuted ? "MUTE" : ("VOL " + Math.round(AndroidBridge.mediaVolume * 100))
                    color: Colours.palette.onSurfaceVariant
                    font.family: root.uiFont
                    font.pixelSize: 12
                }

                Text {
                    text: AndroidBridge.batteryPercent + "%" + (AndroidBridge.batteryCharging ? "+" : "")
                    color: Colours.palette.onSurface
                    font.family: root.uiFont
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Rectangle {
                    height: 26
                    width: ctrlTxt.implicitWidth + 16
                    radius: 13
                    color: root.controlOpen ? Colours.palette.primary : Colours.palette.surfaceContainerHigh
                    Text {
                        id: ctrlTxt
                        anchors.centerIn: parent
                        text: "Ctrl"
                        color: root.controlOpen ? Colours.palette.onPrimary : Colours.palette.primary
                        font.family: root.uiFont
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.controlOpen ? root.closeAll() : root.openControl()
                    }
                }
            }
        }

        // Bottom Caelestia Dock Pill
        Rectangle {
            id: bottomDock
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            height: 44
            width: Math.min(parent.width - 64, dockRow.implicitWidth + 32)
            radius: 22
            color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.surface, 0.88)
            border.color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.outlineVariant, 0.55)
            border.width: HasUpstreamPlugins ? 0 : 1
            visible: !root.launcherOpen

            RowLayout {
                id: dockRow
                anchors.centerIn: parent
                spacing: 14

                Rectangle {
                    height: 28
                    width: appsLbl.implicitWidth + 20
                    radius: 14
                    color: Colours.palette.primaryContainer
                    Text {
                        id: appsLbl
                        anchors.centerIn: parent
                        text: "Apps"
                        color: Colours.palette.primary
                        font.family: root.uiFont
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.openLauncher()
                    }
                }

                Rectangle {
                    height: 28
                    width: themeLbl.implicitWidth + 16
                    radius: 14
                    color: Colours.palette.surfaceContainerHigh
                    Text {
                        id: themeLbl
                        anchors.centerIn: parent
                        text: Colours.scheme
                        color: Colours.palette.tertiary
                        font.family: root.uiFont
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            const order = ["caelestia", "catppuccin", "rosepine", "gruvbox"];
                            const next = order[(order.indexOf(Colours.scheme) + 1) % order.length];
                            Colours.setPreset(next);
                        }
                    }
                }

                Rectangle {
                    height: 28
                    width: oemLbl.implicitWidth + 16
                    radius: 14
                    color: Colours.palette.surfaceContainerHigh
                    Text {
                        id: oemLbl
                        anchors.centerIn: parent
                        text: "OEM"
                        color: Colours.palette.secondary
                        font.family: root.uiFont
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: AndroidBridge.switchToFallbackLauncher()
                    }
                }
            }
        }

        // Control Center Drawer
        Rectangle {
            id: controlPanel
            width: Math.min(parent.width - 28, 430)
            height: 368
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.controlOpen ? 76 : (-height - 96)
            radius: 28
            color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.surface, 0.94)
            border.color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.outlineVariant, 0.65)
            border.width: HasUpstreamPlugins ? 0 : 1
            visible: y > -height

            Behavior on y {
                SpringAnimation { spring: 3.4; damping: 0.34; epsilon: 0.25 }
            }

            MouseArea { anchors.fill: parent } // consume taps inside panel

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 11

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Control Center"
                        color: Colours.palette.onSurface
                        font.family: root.uiFont
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "Done"
                        color: Colours.palette.primary
                        font.family: root.uiFont
                        font.pixelSize: 13
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.closeAll() }
                    }
                }

                // Volume interactive slider bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: AndroidBridge.mediaMuted ? "MUTE" : ("VOL " + Math.round(AndroidBridge.mediaVolume * 100) + "%")
                        color: Colours.palette.onSurfaceVariant
                        font.family: root.uiFont
                        font.pixelSize: 11
                        Layout.preferredWidth: 58
                    }
                    Rectangle {
                        id: volTrack
                        Layout.fillWidth: true
                        height: 28
                        radius: 14
                        color: Colours.palette.surfaceContainerHigh
                        Rectangle {
                            height: parent.height
                            radius: 14
                            width: Math.max(24, parent.width * (AndroidBridge.mediaMuted ? 0 : AndroidBridge.mediaVolume))
                            color: AndroidBridge.mediaMuted ? Colours.palette.outlineVariant : Colours.palette.primary
                        }
                        MouseArea {
                            anchors.fill: parent
                            onPressed: function(mouse) { AndroidBridge.setMediaVolume(Math.max(0, Math.min(1, mouse.x / width))); }
                            onPositionChanged: function(mouse) { if (pressed) AndroidBridge.setMediaVolume(Math.max(0, Math.min(1, mouse.x / width))); }
                        }
                    }
                    Rectangle {
                        width: 52; height: 28; radius: 14
                        color: AndroidBridge.mediaMuted ? Colours.palette.errorContainer : Colours.palette.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: AndroidBridge.mediaMuted ? "Unmute" : "Mute"
                            color: Colours.palette.onSurface
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                        MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setMediaMuted(!AndroidBridge.mediaMuted) }
                    }
                }

                // Brightness interactive slider bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "BRI " + Math.round(AndroidBridge.brightness * 100) + "%"
                        color: Colours.palette.onSurfaceVariant
                        font.family: root.uiFont
                        font.pixelSize: 11
                        Layout.preferredWidth: 58
                    }
                    Rectangle {
                        id: briTrack
                        Layout.fillWidth: true
                        height: 28
                        radius: 14
                        color: Colours.palette.surfaceContainerHigh
                        Rectangle {
                            height: parent.height
                            radius: 14
                            width: Math.max(24, parent.width * AndroidBridge.brightness)
                            color: Colours.palette.secondary
                        }
                        MouseArea {
                            anchors.fill: parent
                            onPressed: function(mouse) { AndroidBridge.setBrightness(Math.max(0.05, Math.min(1, mouse.x / width))); }
                            onPositionChanged: function(mouse) { if (pressed) AndroidBridge.setBrightness(Math.max(0.05, Math.min(1, mouse.x / width))); }
                        }
                    }
                }

                // Theme Presets
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: ["caelestia", "catppuccin", "rosepine", "gruvbox"]
                        Rectangle {
                            Layout.fillWidth: true
                            height: 30
                            radius: 15
                            color: Colours.scheme === modelData ? Colours.palette.primaryContainer : Colours.palette.surfaceContainerHigh
                            border.color: Colours.scheme === modelData ? Colours.palette.primary : "transparent"
                            border.width: 1
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: Colours.scheme === modelData ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                                font.family: root.uiFont
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }
                            MouseArea { anchors.fill: parent; onClicked: Colours.setPreset(modelData) }
                        }
                    }
                }

                // RAM & Storage bars
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            text: "RAM  " + Math.round(AndroidBridge.memUsedMb / 1024 * 10) / 10 + " / " + Math.round(AndroidBridge.memTotalMb / 1024) + " GB"
                            color: Colours.palette.onSurfaceVariant
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 6; radius: 3; color: Colours.palette.surfaceContainerHigh
                            Rectangle { height: parent.height; radius: 3; width: parent.width * root.memRatio; color: Colours.palette.primary }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            text: "DSK  " + Math.round(AndroidBridge.storageUsedGb) + " / " + Math.round(AndroidBridge.storageTotalGb) + " GB"
                            color: Colours.palette.onSurfaceVariant
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 6; radius: 3; color: Colours.palette.surfaceContainerHigh
                            Rectangle { height: parent.height; radius: 3; width: parent.width * root.storageRatio; color: Colours.palette.tertiary }
                        }
                    }
                }

                // Notifications compact box
                Rectangle {
                    Layout.fillWidth: true
                    height: 68
                    radius: 16
                    color: Colours.palette.surfaceContainer
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 3
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Notifications (" + AndroidBridge.notifications.length + ")"
                                color: Colours.palette.onSurface
                                font.family: root.uiFont
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Text {
                                text: AndroidBridge.notificationAccessGranted ? "Active" : "Grant Access"
                                color: AndroidBridge.notificationAccessGranted ? Colours.palette.success : Colours.palette.secondary
                                font.family: root.uiFont
                                font.pixelSize: 10
                                MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: AndroidBridge.openNotificationAccessSettings() }
                            }
                        }
                        Repeater {
                            model: AndroidBridge.notifications.slice(0, 2)
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: (modelData.appName ? modelData.appName + ": " : "") + (modelData.title || modelData.body || "")
                                color: Colours.palette.onSurfaceVariant
                                font.family: root.uiFont
                                font.pixelSize: 10
                            }
                        }
                        Text {
                            visible: AndroidBridge.notifications.length === 0
                            text: AndroidBridge.notificationAccessGranted ? "All caught up" : "Tap Grant Access to mirror notifications"
                            color: Colours.palette.onSurfaceVariant
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                    }
                }

                // Dual Desktop switches
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 17
                        color: AndroidBridge.isHomeAliasEnabled ? Colours.palette.primaryContainer : Colours.palette.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: AndroidBridge.isHomeAliasEnabled ? "Disable HOME" : "Enable HOME"
                            color: Colours.palette.onSurface
                            font.family: root.uiFont
                            font.pixelSize: 11
                        }
                        MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setHomeAliasEnabled(!AndroidBridge.isHomeAliasEnabled) }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 17
                        color: Colours.palette.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: "Default Home"
                            color: Colours.palette.onSurface
                            font.family: root.uiFont
                            font.pixelSize: 11
                        }
                        MouseArea { anchors.fill: parent; onClicked: AndroidBridge.openDefaultHomeChooser() }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 17
                        color: Colours.palette.surfaceContainerHigh
                        Text {
                            anchors.centerIn: parent
                            text: "OEM"
                            color: Colours.palette.secondary
                            font.family: root.uiFont
                            font.pixelSize: 11
                        }
                        MouseArea { anchors.fill: parent; onClicked: AndroidBridge.switchToFallbackLauncher() }
                    }
                }
            }
        }

        // Searchable App Launcher Drawer
        Rectangle {
            id: launcherPanel
            width: Math.min(parent.width - 24, 460)
            height: Math.min(parent.height - 110, 520)
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.launcherOpen ? (parent.height - height - 16) : (parent.height + 96)
            radius: 30
            color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.surface, 0.94)
            border.color: HasUpstreamPlugins ? "transparent" : Qt.alpha(Colours.palette.outlineVariant, 0.65)
            border.width: HasUpstreamPlugins ? 0 : 1
            visible: y < parent.height + 10

            Behavior on y {
                SpringAnimation { spring: 3.4; damping: 0.34; epsilon: 0.25 }
            }

            MouseArea { anchors.fill: parent } // consume taps

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Drag handle & close
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Apps (" + root.filteredApps.length + ")"
                        color: Colours.palette.onSurface
                        font.family: root.uiFont
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "Close"
                        color: Colours.palette.primary
                        font.family: root.uiFont
                        font.pixelSize: 13
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.closeAll() }
                    }
                }

                // Search bar
                Rectangle {
                    Layout.fillWidth: true
                    height: 40
                    radius: 20
                    color: Colours.palette.surfaceContainerHigh

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: Colours.palette.onSurface
                        font.family: root.uiFont
                        font.pixelSize: 14
                        text: root.searchQuery
                        onTextChanged: root.searchQuery = text

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Search apps..."
                            color: Colours.palette.onSurfaceVariant
                            font.family: root.uiFont
                            font.pixelSize: 14
                            visible: searchInput.text.length === 0
                        }
                    }
                }

                GridView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: Math.floor(width / 4)
                    cellHeight: 92
                    model: root.filteredApps

                    delegate: Item {
                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 52
                                height: 52
                                radius: 16
                                color: Colours.palette.surfaceContainer

                                Image {
                                    anchors.centerIn: parent
                                    width: 40
                                    height: 40
                                    source: "image://appicon/" + modelData.packageName
                                    asynchronous: true
                                }
                            }

                            Text {
                                width: 78
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: modelData.label
                                color: Colours.palette.onSurface
                                font.family: root.uiFont
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                AndroidBridge.launchApp(modelData.packageName);
                                root.closeAll();
                            }
                        }
                    }
                }
            }
        }
    }

    // ==================== OVERLAY TOAST LAYER ====================
    PanelWindow {
        id: overlayLayer
        visible: root.toastText !== ""
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "caelestia-toast"
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            visible: root.toastText !== ""
            anchors.top: parent.top
            anchors.topMargin: 74
            anchors.horizontalCenter: parent.horizontalCenter
            height: 36
            width: toastLabel.implicitWidth + 32
            radius: 18
            color: Colours.palette.primaryContainer
            border.color: Colours.palette.primary
            border.width: 1

            Text {
                id: toastLabel
                anchors.centerIn: parent
                text: root.toastText
                color: Colours.palette.onSurface
                font.family: root.uiFont
                font.pixelSize: 12
            }
        }
    }
}
