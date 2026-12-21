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

        Rectangle {
            id: topPill
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.horizontalCenter: parent.horizontalCenter
            height: 44
            width: Math.min(parent.width - 32, barRow.implicitWidth + 32)
            radius: 22
            color: "#CC182230"
            border.color: "#334760"
            border.width: 1

            RowLayout {
                id: barRow
                anchors.centerIn: parent
                spacing: 16

                Text {
                    text: "Caelestia"
                    color: "#B9D4FF"
                    font.pixelSize: 14
                    font.bold: true
                }

                Text {
                    text: "BAT " + AndroidBridge.batteryPercent + "%" + (AndroidBridge.batteryCharging ? "+" : "")
                    color: "#E3EBF5"
                    font.pixelSize: 13
                }

                Text {
                    text: "Apps"
                    color: "#8EC0FF"
                    font.pixelSize: 13
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: root.drawerOpen = !root.drawerOpen
                    }
                }

                Text {
                    text: "OEM"
                    color: "#F3B07A"
                    font.pixelSize: 13
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        onClicked: AndroidBridge.switchToFallbackLauncher()
                    }
                }
            }
        }
    }

    // Overlay Drawer (App Launcher + Dual Desktop Controls)
    PanelWindow {
        id: overlayLayer
        visible: root.drawerOpen || root.toastText !== ""
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.drawerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "caelestia-drawer"
        color: "transparent"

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
                width: Math.min(parent.width - 36, 420)
                height: Math.min(parent.height - 120, 560)
                radius: 28
                color: "#161E2B"
                border.color: "#2E3F57"
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Dual Desktop & Apps"
                            color: "#EAF1FA"
                            font.pixelSize: 18
                            font.bold: true
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "Close"
                            color: "#8EC0FF"
                            font.pixelSize: 14
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                onClicked: root.drawerOpen = false
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            height: 38
                            radius: 19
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
                            height: 38
                            radius: 19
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

                    GridView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: Math.floor(width / 4)
                        cellHeight: 92
                        model: AndroidBridge.installedApps

                        delegate: Item {
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            Column {
                                anchors.centerIn: parent
                                spacing: 6

                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 48
                                    height: 48
                                    source: "image://appicon/" + modelData.packageName
                                    asynchronous: true
                                }

                                Text {
                                    width: 78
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
