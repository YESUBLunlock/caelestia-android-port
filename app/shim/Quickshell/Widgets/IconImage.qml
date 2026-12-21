import QtQuick

Image {
    id: root
    property string source: ""
    property real implicitSize: 24
    implicitWidth: implicitSize
    implicitHeight: implicitSize
    fillMode: Image.PreserveAspectFit
    asynchronous: true
}
