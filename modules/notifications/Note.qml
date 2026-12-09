import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../components" as C
import "../../themes"

Rectangle {
    id: note
    required property var entry
    signal dismiss(real notificationId)
    property bool inArchive: false
    implicitHeight: content.implicitHeight + 16
    color: inArchive ? "transparent" : Theme.raised
    border.width: inArchive ? 0 : Theme.stroke
    border.color: entry.urgent ? Theme.error : Theme.border
    radius: Theme.radius

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            C.Symbol {
                visible: !note.entry.icon || note.entry.icon.endsWith("-symbolic")
                name: note.entry.icon || "dialog-information-symbolic"
                size: 16
                tint: note.entry.urgent ? Theme.error : Theme.secondary
            }
            Image {
                visible: !!note.entry.icon && !note.entry.icon.endsWith("-symbolic")
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                sourceSize: Qt.size(16, 16)
                fillMode: Image.PreserveAspectFit
                source: {
                    if (!visible) return "";
                    const icon = note.entry.icon;
                    if (icon.startsWith("file:")) return icon;
                    if (icon.startsWith("/")) return "file://" + icon.split("/").map(encodeURIComponent).join("/");
                    return Quickshell.iconPath(icon, "dialog-information-symbolic");
                }
            }
            C.Label {
                Layout.fillWidth: true
                text: note.entry.application
                color: note.entry.urgent ? Theme.error : Theme.copper
                font.pixelSize: Theme.secondarySize
            }
            C.Label {
                visible: !!note.entry.receivedAt
                text: visible ? note.entry.receivedAt.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) : ""
                color: Theme.secondary
                font.pixelSize: Theme.captionSize
            }
            C.Action { text: "×"; Accessible.name: qsTr("Dismiss"); onClicked: note.dismiss(note.entry.id) }
        }
        C.Label {
            Layout.fillWidth: true
            text: note.entry.summary
            font.weight: Theme.headingWeight
        }
        C.Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: note.entry.body
            wrapMode: Text.Wrap
            maximumLineCount: 4
            color: Theme.secondary
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: note.entry.ref?.actions ?? []
                C.Action {
                    required property var modelData
                    text: modelData.text
                    onClicked: modelData.invoke()
                }
            }
        }
    }
}
