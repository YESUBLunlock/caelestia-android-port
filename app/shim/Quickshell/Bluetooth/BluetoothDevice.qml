import QtQuick

QtObject {
    id: root
    property string name: ""
    property string deviceName: ""
    property string address: ""
    property bool connected: false
    property bool paired: false
    property bool pairing: false
    property real battery: -1
    property bool batteryAvailable: false
    function connect() {}
    function disconnect() {}
    function pair() {}
    function forget() {}
}
