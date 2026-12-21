import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root

    property bool drawerOpen: false
    property string toastText: ""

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
            onStreamFinished: versionLabel.text = text.trim() || "caelestia-android-port 0.1.0"
        }
    }

    // Background Layer (uses exact upstream PanelWindow bool-anchor + surfaceFormat + WlrLayershell syntax)
    PanelWindow {
        id: bgLayer
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "caelestia-background"
        color: "#0F141B"
        surfaceFormat.opaque: false
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#151D2B" }
                GradientStop { position: 0.55; color: "#0E141D" }
                GradientStop { position: 1.0; color: "#090D12" }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.date, "HH:mm")
                color: "#E8EEF7"
                font.pixelSize: 76
                font.weight: Font.Medium
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.date, "yyyy-MM-dd dddd")
                color: "#9FB0C7"
                font.pixelSize: 18
            }

            Text {
                id: versionLabel
                anchors.horizontalCenter: parent.horizontalCenter
                text: "caelestia-android-port 0.1.0"
                color: "#6C829F"
                font.pixelSize: 13
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Mode: " + AndroidBridge.desktopMode + " | " + AndroidBridge.deviceModel + " | " + AndroidBridge.osVersion
                color: "#52657F"
                font.pixelSize: 12
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Top Bar Layer
    PanelWindow {
        id: barLayer
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "caelestia-bar"
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            id: topPill
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            height: 44
            width: Math.min(parent.width - 24, barRow.implicitWidth + 30)
            radius: 22
            color: "#CC182230"
            border.color: "#334760"
            border.width: 1

            RowLayout {
                id: barRow
                anchors.centerIn: parent
                spacing: 13

                Text {
                    text: "Caelestia"
                    color: "#B9D4FF"
                    font.pixelSize: 13
                    font.bold: true
                }

                Text {
                    text: AndroidBridge.networkType === "wifi" ? "WIFI"
                        : AndroidBridge.networkType === "cellular" ? "5G"
                        : AndroidBridge.networkType === "ethernet" ? "ETH"
                        : "OFF"
                    color: AndroidBridge.networkType === "none" ? "#8E99A8" : "#9EE0B5"
                    font.pixelSize: 12
                }

                Text {
                    text: AndroidBridge.mediaMuted ? "MUTE" : ("VOL " + Math.round(AndroidBridge.mediaVolume * 100) + "%")
                    color: "#D3DEEE"
                    font.pixelSize: 12
                }

                Text {
                    text: "BAT " + AndroidBridge.batteryPercent + "%" + (AndroidBridge.batteryCharging ? "+" : "")
                    color: "#E3EBF5"
                    font.pixelSize: 12
                }

                Text {
                    text: "Apps"
                    color: "#8EC0FF"
                    font.pixelSize: 12
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: {
                            AndroidBridge.refreshStatus();
                            root.drawerOpen = !root.drawerOpen;
                        }
                    }
                }

                Text {
                    text: "OEM"
                    color: "#F3B07A"
                    font.pixelSize: 12
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: AndroidBridge.switchToFallbackLauncher()
                    }
                }
            }
        }
    }

    // Overlay Drawer (Dual Desktop + System Controls + Notifications + App Launcher)
    PanelWindow {
        id: overlayLayer
        visible: root.drawerOpen || root.toastText !== ""
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.drawerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "caelestia-drawer"
        color: "transparent"
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        Rectangle {
            visible: root.drawerOpen
            anchors.fill: parent
            color: "#B80A0E14"

            MouseArea {
                anchors.fill: parent
                onClicked: root.drawerOpen = false
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 28, 430)
                height: Math.min(parent.height - 96, 650)
                radius: 28
                color: "#161E2B"
                border.color: "#2E3F57"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 11

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Dual Desktop & Control"
                            color: "#EAF1FA"
                            font.pixelSize: 17
                            font.bold: true
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "Close"
                            color: "#8EC0FF"
                            font.pixelSize: 13
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                onClicked: root.drawerOpen = false
                            }
                        }
                    }

                    // Dual Desktop Controls
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 18
                            color: AndroidBridge.isHomeAliasEnabled ? "#2A4C7C" : "#243044"
                            Text {
                                anchors.centerIn: parent
                                text: AndroidBridge.isHomeAliasEnabled ? "Disable HOME Entry" : "Enable HOME Entry"
                                color: "#EAF1FA"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: AndroidBridge.setHomeAliasEnabled(!AndroidBridge.isHomeAliasEnabled)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 18
                            color: "#243044"
                            Text {
                                anchors.centerIn: parent
                                text: "Default Home"
                                color: "#EAF1FA"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: AndroidBridge.openDefaultHomeChooser()
                            }
                        }
                    }

                    // System Controls: Volume & Brightness
                    Rectangle {
                        Layout.fillWidth: true
                        height: 82
                        radius: 18
                        color: "#1E293B"
                        border.color: "#2F4059"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: "VOL " + Math.round(AndroidBridge.mediaVolume * 100) + "%"
                                    color: "#D8E2F0"
                                    font.pixelSize: 12
                                    Layout.preferredWidth: 70
                                }
                                Rectangle {
                                    width: 34; height: 24; radius: 12; color: "#2D3E57"
                                    Text { anchors.centerIn: parent; text: "-"; color: "#EAF1FA"; font.pixelSize: 14 }
                                    MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setMediaVolume(AndroidBridge.mediaVolume - 0.1) }
                                }
                                Rectangle {
                                    width: 34; height: 24; radius: 12; color: "#2D3E57"
                                    Text { anchors.centerIn: parent; text: "+"; color: "#EAF1FA"; font.pixelSize: 14 }
                                    MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setMediaVolume(AndroidBridge.mediaVolume + 0.1) }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 24; radius: 12
                                    color: AndroidBridge.mediaMuted ? "#6E3A46" : "#2D3E57"
                                    Text { anchors.centerIn: parent; text: AndroidBridge.mediaMuted ? "Unmute" : "Mute"; color: "#EAF1FA"; font.pixelSize: 11 }
                                    MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setMediaMuted(!AndroidBridge.mediaMuted) }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: "BRI " + Math.round(AndroidBridge.brightness * 100) + "%"
                                    color: "#D8E2F0"
                                    font.pixelSize: 12
                                    Layout.preferredWidth: 70
                                }
                                Rectangle {
                                    width: 34; height: 24; radius: 12; color: "#2D3E57"
                                    Text { anchors.centerIn: parent; text: "-"; color: "#EAF1FA"; font.pixelSize: 14 }
                                    MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setBrightness(AndroidBridge.brightness - 0.1) }
                                }
                                Rectangle {
                                    width: 34; height: 24; radius: 12; color: "#2D3E57"
                                    Text { anchors.centerIn: parent; text: "+"; color: "#EAF1FA"; font.pixelSize: 14 }
                                    MouseArea { anchors.fill: parent; onClicked: AndroidBridge.setBrightness(AndroidBridge.brightness + 0.1) }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignRight
                                    text: "RAM " + Math.round(AndroidBridge.memUsedMb / 1024 * 10) / 10 + "/" + Math.round(AndroidBridge.memTotalMb / 1024) + "G  DSK " + Math.round(AndroidBridge.storageUsedGb) + "/" + Math.round(AndroidBridge.storageTotalGb) + "G"
                                    color: "#8FA4C2"
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }

                    // Notifications Status & Preview
                    Rectangle {
                        Layout.fillWidth: true
                        height: 74
                        radius: 18
                        color: "#1B2534"
                        border.color: "#2C3C53"
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "Notifications (" + AndroidBridge.notifications.length + ")"
                                    color: "#D8E2F0"
                                    font.pixelSize: 12
                                    font.bold: true
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: AndroidBridge.notificationAccessGranted ? "Granted" : "Grant Access"
                                    color: AndroidBridge.notificationAccessGranted ? "#8CD6A8" : "#F3B07A"
                                    font.pixelSize: 11
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        onClicked: AndroidBridge.openNotificationAccessSettings()
                                    }
                                }
                            }

                            Repeater {
                                model: AndroidBridge.notifications.slice(0, 2)
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: (modelData.appName ? modelData.appName + ": " : "") + (modelData.title || modelData.body || "")
                                    color: "#9FB0C7"
                                    font.pixelSize: 11
                                }
                            }

                            Text {
                                visible: AndroidBridge.notifications.length === 0
                                text: AndroidBridge.notificationAccessGranted ? "No active notifications" : "Enable notification access to show alerts"
                                color: "#6E829D"
                                font.pixelSize: 11
                            }
                        }
                    }

                    // Installed Apps Grid
                    GridView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: Math.floor(width / 4)
                        cellHeight: 88
                        model: AndroidBridge.installedApps

                        delegate: Item {
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            Column {
                                anchors.centerIn: parent
                                spacing: 5

                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 46
                                    height: 46
                                    source: "image://appicon/" + modelData.packageName
                                    asynchronous: true
                                }

                                Text {
                                    width: 76
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.label
                                    color: "#D8E2F0"
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    AndroidBridge.launchApp(modelData.packageName);
                                    root.drawerOpen = false;
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: root.toastText !== ""
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36
            anchors.horizontalCenter: parent.horizontalCenter
            height: 36
            width: toastLabel.implicitWidth + 32
            radius: 18
            color: "#DD1F2A3A"

            Text {
                id: toastLabel
                anchors.centerIn: parent
                text: root.toastText
                color: "#EAF1FA"
                font.pixelSize: 12
            }
        }
    }
}
