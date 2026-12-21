import QtQuick

QtObject {
    id: root
    property string name: ""
    property string description: ""
    signal pressed()
    signal released()
}
