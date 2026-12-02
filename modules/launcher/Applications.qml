pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: catalog
    property var entries: []
    property bool ready: false
    property bool failed: false

    Process {
        running: true
        command: ["/usr/bin/python3", Quickshell.shellPath("modules/launcher/applications.py")]
        stdout: SplitParser {
            onRead: line => {
                catalog.entries = JSON.parse(line);
                catalog.ready = true;
            }
        }
        onExited: catalog.failed = true
    }
}
