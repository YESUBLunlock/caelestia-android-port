import QtQuick

QtObject {
    property string config: ""
    property string configDirectory: ""
    property bool active: false
    property bool responseRequired: false
    property string message: ""
    property int messageIsError: 0
    signal completed(int result)
    signal error(int error)
    signal pamMessage()
    function start() { completed(PamResult.Error); }
    function abort() {}
    function respond(text) {}
}
