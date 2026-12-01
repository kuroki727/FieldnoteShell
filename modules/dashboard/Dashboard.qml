import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../../components" as C
import "../../services" as Services
import "../../themes"
import "." as DashboardComponents

C.Overlay {
    id: window
    property bool calendarOnly: false
    anchors.right: !calendarOnly
    margins.right: calendarOnly ? 0 : 12
    implicitWidth: Math.min(calendarOnly ? 328 : 470, screen?.width ?? 470)
    implicitHeight: Math.min(calendarOnly ? 260 : 790, (screen?.height ?? 900) - 70)
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(candidate => candidate.isPlaying) ?? players[0] ?? null
    SystemClock { id: clock; precision: SystemClock.Minutes }
    ScrollView {
        anchors { fill: parent; margins: 15 }
        contentWidth: availableWidth
        clip: true
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: Services.State.view = ""

        ColumnLayout {
            width: parent.width
            spacing: Theme.gap
            RowLayout {
                Layout.fillWidth: true
                C.Label {
                    Layout.fillWidth: true
                    text: window.calendarOnly ? "Calendar" : "The Daily Field Notes"
                    font.family: Theme.serif
                    font.pixelSize: window.calendarOnly ? 23 : 29
                }
                C.Action { text: "×"; Accessible.name: "Close"; onClicked: Services.State.view = "" }
            }
            Loader {
                Layout.fillWidth: true
                active: !window.calendarOnly
                sourceComponent: ColumnLayout {
                    C.Label {
                        text: (clock.hours < 12 ? "Good morning" : clock.hours < 18 ? "Good afternoon" : "Good evening")
                            + "  ·  " + Qt.formatDate(clock.date, "dddd, d MMMM")
                        color: Theme.copper
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 134
                        color: Theme.raised
                        radius: Theme.radius
                        clip: true
                        Image {
                            anchors.fill: parent
                            source: "../../assets/local/dashboard.jpg"
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 736
                        }
                    }
                    DashboardComponents.Weather { Layout.fillWidth: true }
                }
            }
            DashboardComponents.Calendar { Layout.fillWidth: true }
            Loader {
                Layout.fillWidth: true
                active: !window.calendarOnly
                sourceComponent: ColumnLayout {
                    spacing: Theme.gap
                    C.Label {
                        Layout.fillWidth: true
                        text: window.player ? [window.player.trackTitle || window.player.identity, window.player.trackArtist].filter(Boolean).join("  ·  ") : "No active media player"
                        color: Theme.copper
                    }
                    RowLayout {
                        visible: window.player !== null
                        C.Action { text: "Previous"; enabled: window.player?.canGoPrevious ?? false; onClicked: window.player.previous() }
                        C.Action { text: window.player?.isPlaying ? "Pause" : "Play"; enabled: window.player?.canTogglePlaying ?? false; onClicked: window.player.togglePlaying() }
                        C.Action { text: "Next"; enabled: window.player?.canGoNext ?? false; onClicked: window.player.next() }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        C.Action {
                            text: Services.System.output?.muted ? "Unmute" : "Volume"
                            enabled: Services.System.output !== null
                            onClicked: Services.System.output.muted = !Services.System.output.muted
                        }
                        C.Level {
                            Layout.fillWidth: true
                            enabled: Services.System.output !== null
                            value: Services.System.output?.volume ?? 0
                            onMoved: Services.System.output.volume = value
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        C.Label { text: "Brightness" }
                        C.Level {
                            Layout.fillWidth: true
                            enabled: Services.System.maxBrightness > 0
                            value: enabled ? Services.System.brightness / Services.System.maxBrightness : 0
                            live: false
                            onMoved: Services.System.updateBrightness(value * 100)
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 3
                        C.Action { text: "Wi-Fi"; enabled: Services.System.wifiAllowed; selected: Services.System.wifi; onClicked: Services.System.toggleWifi() }
                        C.Action { text: "Bluetooth"; enabled: Services.System.bluetooth !== null; selected: Services.System.bluetooth?.enabled ?? false; onClicked: Services.System.toggleBluetooth() }
                        C.Action { text: "Night Light"; enabled: !Services.System.nightBusy; selected: Services.System.nightLight; onClicked: Services.System.toggleNight() }
                        C.Action { text: "Do Not Disturb"; selected: Services.State.dnd; onClicked: Services.State.dnd = !Services.State.dnd }
                    }
                    C.Label {
                        text: Services.System.battery?.isPresent
                            ? "Battery " + Math.round(Services.System.battery.percentage * 100) + "%  ·  " + (UPower.onBattery ? "on battery" : "AC power") : "Battery unavailable"
                    }
                    DashboardComponents.Metrics { Layout.fillWidth: true }
                    C.Label { text: Services.System.nightError; color: Theme.error; visible: text !== "" }
                    RowLayout {
                        C.Action { text: "Obsidian"; onClicked: { Services.System.command(["xdg-open", "obsidian://open"]); Services.State.view = ""; } }
                        C.Action { text: "Settings"; onClicked: Services.State.view = "settings" }
                        C.Action { text: "Power"; onClicked: Services.State.view = "power" }
                    }
                }
            }
        }
    }
}
