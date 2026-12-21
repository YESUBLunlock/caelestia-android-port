import QtQuick

QtObject {
    id: root
    property string path: ""
    property bool blockLoading: false
    property bool watchChanges: false
    property bool preload: false
    signal loaded()
    signal loadFailed(int error)
    signal fileChanged()

    function text() { return ""; }
    function setText(content) {}
    function reload() { loaded(); }
    function waitForJob() {}
}
