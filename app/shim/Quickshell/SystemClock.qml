import QtQuick

QtObject {
    id: root

    enum Precision {
        Hours = 0,
        Minutes = 1,
        Seconds = 2
    }

    property int precision: SystemClock.Seconds
    property bool enabled: true
    property date date: new Date()

    property Timer _timer: Timer {
        interval: root.precision === SystemClock.Seconds ? 1000 : 15000
        repeat: true
        running: root.enabled
        triggeredOnStart: true
        onTriggered: root.date = new Date()
    }
}
