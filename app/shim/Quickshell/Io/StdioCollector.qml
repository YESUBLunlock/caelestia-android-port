import QtQuick

QtObject {
    id: root
    property string text: ""
    property bool waitForEnd: true
    signal streamFinished()

    function feed(chunk) {
        text = chunk;
    }

    function finish() {
        streamFinished();
    }
}
