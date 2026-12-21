import QtQuick
import Quickshell

QtObject {
    id: root
    property string name: ""
    property string description: ""
    property string nickname: ""
    property bool isSink: true
    property bool isStream: false
    property bool ready: true
    property bool bindToBridge: false
    property QtObject audio: QtObject {
        property real volume: (root.bindToBridge && Quickshell.bridge) ? Quickshell.bridge.mediaVolume : 0.5
        property bool muted: (root.bindToBridge && Quickshell.bridge) ? Quickshell.bridge.mediaMuted : false
        onVolumeChanged: {
            if (root.bindToBridge && Quickshell.bridge)
                Quickshell.bridge.setMediaVolume(volume);
        }
        onMutedChanged: {
            if (root.bindToBridge && Quickshell.bridge)
                Quickshell.bridge.setMediaMuted(muted);
        }
    }
}
