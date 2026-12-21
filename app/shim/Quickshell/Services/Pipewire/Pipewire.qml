pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root
    property var defaultAudioSink: PwNode {
        id: _sink
        name: "android-speaker"
        isSink: true
        bindToBridge: true
    }
    property var defaultAudioSource: PwNode {
        id: _src
        name: "android-mic"
        isSink: false
        bindToBridge: false
    }
    property var preferredDefaultAudioSink: defaultAudioSink
    property var preferredDefaultAudioSource: defaultAudioSource
    property var nodes: ScriptModel { values: [root.defaultAudioSink, root.defaultAudioSource] }
}
