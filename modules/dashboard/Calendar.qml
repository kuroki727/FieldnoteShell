import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components" as C
import "../../themes"

ColumnLayout {
    id: calendar
    property date month: new Date(new Date().getFullYear(), new Date().getMonth(), 1)
    function step(offset) {
        month = new Date(month.getFullYear(), month.getMonth() + offset, 1);
    }
    RowLayout {
        Layout.fillWidth: true
        C.Action { text: "‹"; Accessible.name: "Previous month"; onClicked: calendar.step(-1) }
        C.Label {
            text: Qt.formatDate(calendar.month, "MMMM yyyy")
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
            font.family: Theme.prose
            font.pixelSize: Theme.headingSize
        }
        C.Action { text: "›"; Accessible.name: "Next month"; onClicked: calendar.step(1) }
    }
    DayOfWeekRow {
        Layout.fillWidth: true
        locale: Qt.locale()
        delegate: C.Label {
            required property string shortName
            text: shortName
            horizontalAlignment: Text.AlignHCenter
            color: Theme.secondary
        }
    }
    MonthGrid {
        Layout.fillWidth: true
        Layout.preferredHeight: 156
        locale: Qt.locale()
        month: calendar.month.getMonth()
        year: calendar.month.getFullYear()
        delegate: C.Label {
            required property var model
            text: model.day
            color: model.today ? Theme.copper : model.month === calendar.month.getMonth() ? Theme.ink : Theme.secondary
            opacity: model.month === calendar.month.getMonth() ? 1 : 0.58
            font.weight: model.today ? Theme.headingWeight : Theme.regularWeight
            font.family: Theme.mono
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
