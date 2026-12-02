import QtQuick
import "../../components" as C
import "." as DashboardComponents

C.ManagedPopup {
    id: popup
    implicitWidth: 310
    implicitHeight: calendar.implicitHeight + 20

    DashboardComponents.Calendar {
        id: calendar
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: popup.closePopup()
    }
}
