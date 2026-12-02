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
    anchors.top: false
    margins.top: 0
    implicitWidth: Math.min(560, (screen?.width ?? 576) - 16)
    implicitHeight: palette.implicitHeight + 28

    readonly property string query: search.text.trim()
    readonly property bool home: query === ""
    property int selected: 0
    readonly property var applications: Applications.entries.map(app => {
        const description = app.comment.trim() || app.genericName.trim();
        return {
            name: app.name,
            app,
            description: description === app.name ? "" : description,
            fields: [app.name, app.genericName, app.comment, ...app.keywords, app.id].map(field => field.normalize("NFC"))
        };
    }).sort((a, b) => a.name.localeCompare(b.name) || a.app.id.localeCompare(b.app.id))
    readonly property var terminalEntries: new Map(DesktopEntries.applications.values
        .filter(entry => entry.runInTerminal).map(entry => [entry.id, entry]))
    readonly property var appIndex: new Map(applications.map(item => [item.app.id, item]))
    readonly property var recent: [...new Set(Services.State.recent)].map(id => appIndex.get(id)).filter(Boolean)
    readonly property var results: {
        if (home) return recent.concat(applications);

        const terms = query.normalize("NFC").split(/\s+/);
        return applications.map(item => {
            const rank = terms.reduce((total, term) => total + Math.max(...item.fields.map(
                (field, i) => Search.score(field, term) - i * 2)), 0);
            return {item, rank};
        }).filter(match => isFinite(match.rank))
            .sort((a, b) => b.rank - a.rank || a.item.name.localeCompare(b.item.name))
            .map(match => match.item);
    }
    readonly property var rows: {
        const entries = [];
        for (let i = 0; i < results.length; ++i) {
            if (home && i === 0 && recent.length > 0)
                entries.push({title: qsTr("Recent"), height: 25});
            if (home && i === recent.length)
                entries.push({title: qsTr("All Applications"), height: 25});
            const item = results[i];
            entries.push({resultIndex: i, item, height: item.description ? 47 : 40});
        }
        return entries;
    }

    readonly property int listHeight: {
        const limit = Math.min(Math.max(66, (screen?.height ?? 768) - 155), 370);
        let height = 0;
        for (const row of rows) {
            const next = height + (height > 0 ? 2 : 0) + row.height;
            if (next >= limit) return limit;
            height = next;
        }
        return height;
    }

    onHomeChanged: if (Theme.duration > 0) reveal.restart()

    onResultsChanged: selected = Math.min(selected, Math.max(0, results.length - 1))

    function resetScroll() {
        if (selected === 0) entriesView.positionViewAtBeginning();
    }

    function select(index) {
        selected = results.length ? Math.max(0, Math.min(index, results.length - 1)) : 0;
        const row = rows.findIndex(entry => entry.resultIndex === selected);
        if (row >= 0) {
            entriesView.forceLayout();
            entriesView.positionViewAtIndex(row, ListView.Contain);
        }
    }

    function run(index) {
        const app = results[index]?.app;
        if (!app) return;
        Services.State.record(app.id);
        const desktopEntry = app.terminal ? terminalEntries.get(app.id) : null;
        if (desktopEntry?.runInTerminal && desktopEntry.command.length
                && desktopEntry.execString === app.exec && desktopEntry.workingDirectory === app.directory) {
            Quickshell.execDetached({
                command: ["kitty", "--config", Quickshell.shellPath("kitty/fieldnote.conf"), "--", ...desktopEntry.command],
                workingDirectory: desktopEntry.workingDirectory
            });
        } else {
            Quickshell.execDetached(["gio", "launch", app.filename]);
        }
        Services.State.view = "";
    }

    ColumnLayout {
        id: palette
        anchors { fill: parent; margins: 14 }
        spacing: 8

        C.Field {
            id: search
            Layout.fillWidth: true
            Layout.preferredHeight: 47
            placeholderText: qsTr("Search applications")
            leftPadding: 40
            font.pixelSize: Theme.headingSize
            selectByMouse: true
            background: Rectangle { radius: Theme.radius; color: Theme.ground }
            Accessible.name: placeholderText
            onTextChanged: {
                window.selected = 0;
                Qt.callLater(window.resetScroll);
            }
            onAccepted: window.run(window.selected)
            focus: true
            Component.onCompleted: forceActiveFocus()
            Keys.onEscapePressed: Services.State.view = ""
            Keys.onDownPressed: window.select(window.selected + 1)
            Keys.onUpPressed: window.select(window.selected - 1)

            C.Symbol {
                name: "system-search-symbolic"
                tint: Theme.secondary
                anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
            }
        }

        ListView {
            id: entriesView
            Layout.fillWidth: true
            Layout.preferredHeight: window.listHeight
            reuseItems: true
            visible: count > 0
            spacing: 2
            clip: true
            model: window.rows
            boundsBehavior: Flickable.StopAtBounds

            NumberAnimation {
                id: reveal
                target: entriesView
                property: "opacity"
                from: 0.72
                to: 1
                duration: Theme.duration
                easing.type: Easing.OutCubic
            }

            delegate: Loader {
                id: row
                required property var modelData
                width: ListView.view.width
                height: modelData.height
                sourceComponent: modelData.title ? sectionHeader : applicationRow

                Component {
                    id: sectionHeader
                    C.Label {
                        leftPadding: 8
                        bottomPadding: 3
                        verticalAlignment: Text.AlignBottom
                        text: row.modelData.title ?? ""
                        color: Theme.secondary
                        font.pixelSize: Theme.secondarySize
                        font.weight: Theme.headingWeight
                    }
                }

                Component {
                    id: applicationRow
                    LauncherEntry {
                        result: row.modelData.item
                        selected: window.selected === row.modelData.resultIndex
                        onInvoked: window.run(row.modelData.resultIndex)
                    }
                }
            }
        }

        C.Label {
            visible: window.results.length === 0
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.preferredHeight: 29
            verticalAlignment: Text.AlignVCenter
            text: Applications.failed ? qsTr("Application list unavailable")
                : !Applications.ready ? qsTr("Loading applications…")
                : window.home ? qsTr("No applications") : qsTr("No matches")
            color: Theme.secondary
        }

        C.Label {
            Layout.fillWidth: true
            Layout.leftMargin: 5
            text: window.results.length > 0 ? qsTr("↑/↓ Select   ↵ Open   Esc Close") : qsTr("Esc Close")
            color: Theme.secondary
            font.pixelSize: Theme.secondarySize
        }
    }
}
