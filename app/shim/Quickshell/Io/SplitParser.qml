import QtQuick

QtObject {
    id: root
    property string splitMarker: "\n"
    signal read(string data)

    function feed(chunk) {
        if (!chunk)
            return;
        const parts = chunk.split(splitMarker);
        for (let i = 0; i < parts.length; ++i) {
            if (parts[i].length > 0)
                read(parts[i]);
        }
    }

    function finish() {}
}
