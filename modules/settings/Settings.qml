import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.Overlay {
    id: window
    implicitWidth: Math.min(650, screen?.width ?? 650)
    implicitHeight: Math.min(490, (screen?.height ?? 700) - 70)
    readonly property var sections: ["Appearance", "Wallpaper", "Panel", "Display", "Audio", "Network", "Notifications", "Keyboard", "Animations", "About"]
    property int section: 0

    ColumnLayout {
        anchors { fill: parent; margins: 15 }
        spacing: Theme.gap
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: Services.State.view = ""
        RowLayout {
            Layout.fillWidth: true
            C.Label { Layout.fillWidth: true; text: "Fieldnote Settings"; font.family: Theme.serif; font.pixelSize: 28 }
            C.Action { text: "×"; Accessible.name: "Close"; onClicked: Services.State.view = "" }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 2
                Repeater {
                    model: window.sections
                    C.Action {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        text: modelData
                        selected: window.section === index
                        onClicked: window.section = index
                    }
                }
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                clip: true
                ColumnLayout {
                    width: parent.width
                    spacing: Theme.gap
                    C.Label { text: window.sections[window.section]; font.family: Theme.serif; font.pixelSize: 22 }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: [appearance, wallpaper, panel, display, audio, network, alerts, keyboard, animation, about][window.section]
                    }
                    C.Label { Layout.fillWidth: true; text: Services.State.panelError; color: Theme.error; visible: text !== "" }
                }
            }
        }
    }

    Component {
        id: appearance
        ColumnLayout {
            Repeater {
                model: Theme.names
                C.Action {
                    required property int index
                    required property string modelData
                    text: modelData
                    selected: Services.State.theme === index
                    onClicked: Services.State.theme = index
                }
            }
        }
    }
    Component {
        id: wallpaper
        ColumnLayout {
            C.Label { text: "Absolute path to a local image" }
            C.Field { id: path; text: Services.State.wallpaper; Layout.fillWidth: true; onAccepted: applyWallpaper.clicked() }
            RowLayout {
                C.Action {
                    id: applyWallpaper
                    text: "Apply"
                    enabled: path.text.startsWith("/")
                    onClicked: Services.State.wallpaper = path.text
                }
                C.Action { text: "Use default"; onClicked: { Services.State.wallpaper = ""; path.text = ""; } }
            }
        }
    }
    Component {
        id: panel
        C.Action { text: Services.State.panel ? "Hide panel" : "Show panel"; onClicked: Services.State.panel = !Services.State.panel }
    }
    Component {
        id: display
        ColumnLayout {
            Repeater {
                model: Hyprland.monitors
                C.Label {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.name + "   " + modelData.width + " × " + modelData.height + "   ×" + modelData.scale
                }
            }
        }
    }
    Component {
        id: audio
        ColumnLayout {
            C.Label { text: Services.System.output ? "Output volume" : "Audio output unavailable" }
            C.Level { Layout.fillWidth: true; enabled: !!Services.System.output; value: Services.System.output?.volume ?? 0; onMoved: Services.System.output.volume = value }
            C.Action {
                text: Services.System.microphone?.muted ? "Unmute microphone" : "Mute microphone"
                enabled: !!Services.System.microphone
                onClicked: Services.System.microphone.muted = !Services.System.microphone.muted
            }
        }
    }
    Component {
        id: network
        ColumnLayout {
            C.Action { text: Services.System.wifi ? "Turn Wi-Fi off" : "Turn Wi-Fi on"; enabled: Services.System.wifiAllowed; onClicked: Services.System.toggleWifi() }
            C.Label { text: "Forecast city" }
            C.Field {
                id: city
                Layout.fillWidth: true
                text: Services.State.city
                maximumLength: 100
                placeholderText: "City name"
                onAccepted: Services.State.city = text.trim()
            }
            C.Action { text: "Save city"; onClicked: Services.State.city = city.text.trim() }
        }
    }
    Component {
        id: alerts
        C.Action { text: "Do Not Disturb"; selected: Services.State.dnd; onClicked: Services.State.dnd = !Services.State.dnd }
    }
    Component {
        id: keyboard
        C.Label { text: "English / Russian   ·   Alt+Shift   ·   " + Services.System.layout; font.family: Theme.mono }
    }
    Component {
        id: animation
        C.Action { text: "Reduced motion"; selected: Services.State.reducedMotion; onClicked: Services.State.reducedMotion = !Services.State.reducedMotion }
    }
    Component {
        id: about
        C.Label { text: "Fieldnote Shell  ·  Quickshell and Hyprland"; font.family: Theme.mono }
    }
}
