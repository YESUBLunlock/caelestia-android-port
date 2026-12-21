import QtQuick

QtObject {
    property string identity: ""
    property string trackTitle: ""
    property string trackArtist: ""
    property string trackAlbum: ""
    property string trackArtUrl: ""
    property int playbackState: MprisPlaybackState.Stopped
    property int loopState: MprisLoopState.None
    property real position: 0
    property real length: 0
    property real volume: 1.0
    property bool canPlay: false
    property bool canPause: false
    property bool canGoNext: false
    property bool canGoPrevious: false
    property bool shuffle: false
    function play() {}
    function pause() {}
    function togglePlaying() {}
    function next() {}
    function previous() {}
}
