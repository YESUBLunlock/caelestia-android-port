pragma Singleton
import QtQuick

QtObject {
    id: root

    property bool committed: true
    property string current: "qrc:/upstream/assets/wallpaper.webp"
    property string currentCommitted: current
    property var colours: []
    property var model: null

    signal analysisDone(bool committed)

    function commit() {
        currentCommitted = current;
        committed = true;
    }

    function reset() {
        current = currentCommitted;
        committed = true;
    }

    function setRandom(doCommit) {
        if (doCommit !== false)
            commit();
    }

    function setWallpaper(path, doCommit) {
        if (!path)
            return;
        current = path;
        if (doCommit !== false)
            commit();
        else
            committed = false;
    }

    function defaultWallpaper() {
        return "qrc:/upstream/assets/wallpaper.webp";
    }

    function categoryFor(entry) {
        return "";
    }
}
