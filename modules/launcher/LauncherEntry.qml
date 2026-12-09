import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../components" as C
import "../../themes"

Rectangle {
    id: entry
    required property var result
    property bool selected: false
    signal invoked()

    radius: Theme.radius
    color: selected ? Theme.activeSurface : hover.hovered ? Theme.raised : "transparent"
    Rectangle {
        visible: entry.selected
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 4 }
        width: Theme.stroke * 2
        color: Theme.moss
    }
    Accessible.role: Accessible.ListItem
    Accessible.name: result?.name ?? ""
    Accessible.description: result?.description ?? ""
    Accessible.selected: selected
    Accessible.onPressAction: invoked()
    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration } }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 8; topMargin: 4; bottomMargin: 4 }
        spacing: 8

        Image {
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            source: {
                const icon = entry.result?.app.icon ?? "";
                return icon.startsWith("/") ? "file://" + icon.split("/").map(encodeURIComponent).join("/")
                    : Quickshell.iconPath(icon || "application-x-executable", "application-x-executable");
            }
            sourceSize: Qt.size(32, 32)
            fillMode: Image.PreserveAspectFit
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            C.Label {
                id: title
                Layout.fillWidth: true
                text: entry.result?.name ?? ""
                color: entry.selected ? Theme.selectionForeground : Theme.ink
                font.weight: entry.selected ? Theme.headingWeight : Theme.regularWeight
            }
            C.Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: entry.result?.description ?? ""
                color: Theme.secondary
                font.pixelSize: Theme.secondarySize
            }
        }
    }

    ToolTip {
        visible: hover.hovered && (title.truncated || (entry.result?.description ?? "") !== "")
        delay: 600
        text: [entry.result.name, entry.result?.description].filter(Boolean).join("\n")
        font.family: Theme.prose
        font.pixelSize: Theme.secondarySize
    }
    HoverHandler { id: hover }
    TapHandler { onTapped: entry.invoked() }
}
