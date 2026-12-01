import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../components" as C
import "../../services" as Services
import "../../themes"
import "Search.js" as Search

C.Overlay {
    id: window
    implicitWidth: Math.min(600, screen?.width ?? 600)
    implicitHeight: Math.min(440, (screen?.height ?? 768) - 70)
    readonly property var actions: [
        {name: "Field Dashboard", view: "dashboard", icon: "preferences-system"},
        {name: "Fieldnote Settings", view: "settings", icon: "preferences-desktop"},
        {name: "Power menu", view: "power", icon: "system-shutdown"},
        {name: "Notification archive", view: "notifications", icon: "dialog-information"}
    ]
    readonly property var results: {
        const query = search.text.trim();
        if (query.startsWith("=")) {
            const value = Search.calculate(query.slice(1));
            return value === null ? [] : [{name: String(value), result: true, icon: "accessories-calculator"}];
        }
        const options = DesktopEntries.applications.values.map(app => ({
            name: app.name, icon: app.icon, app: app, rank: Search.score(app.name + " " + app.id, query)
                + (Services.State.favorites.includes(app.id) ? 20 : 0)
                + (Services.State.recent.includes(app.id) ? (24 - Services.State.recent.indexOf(app.id)) / 2 : 0)
        }));
        return options.concat(actions.map(action => ({name: action.name, view: action.view, icon: action.icon, rank: Search.score(action.name, query)})))
            .filter(item => isFinite(item.rank))
            .sort((a, b) => b.rank - a.rank || a.name.localeCompare(b.name)).slice(0, 60);
    }

    function run(index) {
        const item = results[index];
        if (!item) return;
        if (item.result) {
            Services.System.command(["wl-copy", "--", item.name]);
        } else if (item.app) {
            Services.State.record(item.app.id);
            if (item.app.runInTerminal) {
                Quickshell.execDetached({
                    command: ["kitty", "--config", Quickshell.shellPath("kitty/fieldnote.conf"), "--", ...item.app.command],
                    workingDirectory: item.app.workingDirectory
                });
            } else {
                item.app.execute();
            }
        }
        Services.State.view = item.view ?? "";
    }
    function favorite(index) {
        const app = results[index]?.app;
        if (!app) return;
        Services.State.favorites = Services.State.favorites.includes(app.id)
            ? Services.State.favorites.filter(id => id !== app.id) : [...Services.State.favorites, app.id];
    }

    ColumnLayout {
        anchors { fill: parent; margins: 14 }
        spacing: Theme.gap
        C.Label { text: "Fieldnote Launcher"; font.family: Theme.serif; font.pixelSize: 25 }
        C.Field {
            id: search
            Layout.fillWidth: true
            placeholderText: "Search apps and actions  ·  = arithmetic"
            selectByMouse: true
            onTextChanged: resultsList.currentIndex = 0
            onAccepted: window.run(resultsList.currentIndex)
            Component.onCompleted: forceActiveFocus()
            Keys.onEscapePressed: Services.State.view = ""
            Keys.onDownPressed: resultsList.incrementCurrentIndex()
            Keys.onUpPressed: resultsList.decrementCurrentIndex()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_F2) {
                    window.favorite(resultsList.currentIndex);
                    event.accepted = true;
                }
            }
        }
        ListView {
            id: resultsList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: window.results
            currentIndex: 0
            highlight: Rectangle { color: Theme.raised; radius: Theme.radius }
            highlightMoveDuration: Theme.duration
            delegate: Item {
                id: entry
                required property int index
                required property var modelData
                width: ListView.view.width
                height: 37
                RowLayout {
                    anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                    Image {
                        source: Quickshell.iconPath(entry.modelData.icon || "application-x-executable", "application-x-executable")
                        sourceSize.width: 22
                        sourceSize.height: 22
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                    }
                    C.Label { Layout.fillWidth: true; text: entry.modelData.name }
                    C.Label {
                        color: Theme.moss
                        text: entry.modelData.app && Services.State.favorites.includes(entry.modelData.app.id) ? "★" : ""
                    }
                }
                TapHandler {
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onTapped: (point, button) => {
                        if (button === Qt.RightButton) window.favorite(entry.index);
                        else window.run(entry.index);
                    }
                }
            }
        }
        C.Label {
            text: window.results.length ? "Enter  Open or copy   ·   F2  Favorite   ·   Esc  Close" : "No matches"
            color: Theme.secondary
            font.family: Theme.mono
            font.pixelSize: 11
        }
    }
}
