import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../../components" as C
import "../../services"
import "../../themes"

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
        Keys.onEscapePressed: State.view = ""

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
                C.Action { text: "×"; Accessible.name: "Close"; onClicked: State.view = "" }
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
                    Weather { Layout.fillWidth: true }
                }
            }
            Calendar { Layout.fillWidth: true }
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
                            text: System.output?.muted ? "Unmute" : "Volume"
                            enabled: System.output !== null
                            onClicked: System.output.muted = !System.output.muted
                        }
                        C.Level {
                            Layout.fillWidth: true
                            enabled: System.output !== null
                            value: System.output?.volume ?? 0
                            onMoved: System.output.volume = value
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        C.Label { text: "Brightness" }
                        C.Level {
                            Layout.fillWidth: true
                            enabled: System.maxBrightness > 0
                            value: enabled ? System.brightness / System.maxBrightness : 0
                            live: false
                            onMoved: System.updateBrightness(value * 100)
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 3
                        implicitHeight: childrenRect.height
                        C.Action { text: "Wi-Fi"; enabled: System.wifiAllowed; selected: System.wifi; onClicked: System.toggleWifi() }
                        C.Action { text: "Bluetooth"; enabled: System.bluetooth !== null; selected: System.bluetooth?.enabled ?? false; onClicked: System.toggleBluetooth() }
                        C.Action { text: "Night Light"; enabled: !System.nightBusy; selected: System.nightLight; onClicked: System.toggleNight() }
                        C.Action { text: "Do Not Disturb"; selected: State.dnd; onClicked: State.dnd = !State.dnd }
                    }
                    C.Label {
                        text: System.battery?.isPresent
                            ? "Battery " + Math.round(System.battery.percentage * 100) + "%  ·  " + (UPower.onBattery ? "on battery" : "AC power") : "Battery unavailable"
                    }
                    Metrics { Layout.fillWidth: true }
                    C.Label { text: System.nightError; color: Theme.error; visible: text !== "" }
                    RowLayout {
                        C.Action { text: "Obsidian"; onClicked: { System.command(["xdg-open", "obsidian://open"]); State.view = ""; } }
                        C.Action { text: "Settings"; onClicked: State.view = "settings" }
                        C.Action { text: "Power"; onClicked: State.view = "power" }
                    }
                }
            }
        }
    }
}
