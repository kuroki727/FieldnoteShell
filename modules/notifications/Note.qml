import QtQuick
import QtQuick.Layouts
import "../../components" as C
import "../../themes"

Rectangle {
    id: note
    required property var entry
    signal dismiss()
    implicitHeight: content.implicitHeight + 18
    color: Theme.raised
    border.color: entry.urgent ? Theme.error : Theme.border
    radius: Theme.radius

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9 }
        RowLayout {
            Layout.fillWidth: true
            C.Label {
                Layout.fillWidth: true
                text: note.entry.application
                color: note.entry.urgent ? Theme.error : Theme.copper
                font.family: Theme.mono
                font.pixelSize: 11
            }
            C.Action { text: "×"; Accessible.name: "Dismiss"; onClicked: note.dismiss() }
        }
        C.Label {
            Layout.fillWidth: true
            text: note.entry.summary
            font.bold: true
        }
        C.Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: note.entry.body
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
        Flow {
            Layout.fillWidth: true
            implicitHeight: childrenRect.height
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
