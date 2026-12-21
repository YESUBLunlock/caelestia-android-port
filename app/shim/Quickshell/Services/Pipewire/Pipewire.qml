pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root
    property var defaultAudioSink: PwNode { id: _sink; name: "android-speaker" }
    property var defaultAudioSource: PwNode { id: _src; name: "android-mic"; isSink: false }
    property var preferredDefaultAudioSink: defaultAudioSink
    property var preferredDefaultAudioSource: defaultAudioSource
    property var nodes: ScriptModel { values: [root.defaultAudioSink, root.defaultAudioSource] }
}
