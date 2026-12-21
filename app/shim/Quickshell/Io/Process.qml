import QtQuick
import Quickshell

QtObject {
    id: root

    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property var environment: ({})

    signal exited(int exitCode, int exitStatus)

    function exec(cmd) {
        if (cmd !== undefined)
            command = cmd;
        running = true;
    }

    function write(data) {}

    onRunningChanged: {
        if (!running)
            return;
        Qt.callLater(function() {
            let output = "";
            if (Quickshell.bridge && command && command.length > 0) {
                output = Quickshell.bridge.execShimmedCommand(command) || "";
            }
            if (stdout) {
                if (typeof stdout.feed === "function")
                    stdout.feed(output);
                else if (stdout.text !== undefined)
                    stdout.text = output;
                if (typeof stdout.finish === "function")
                    stdout.finish();
            }
            root.running = false;
            root.exited(0, 0);
        });
    }
}
