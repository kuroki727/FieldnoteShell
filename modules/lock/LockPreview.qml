import QtQuick
import "../../components" as C

C.ManagedPopup {
    id: window
    timed: false
    anchors.top: false
    margins.top: 0
    implicitWidth: Math.min(1040, (screen?.width ?? 1064) - 24)
    implicitHeight: Math.min(600, (screen?.height ?? 624) - 24)

    LockStatus { id: readings }

    LockView {
        anchors.fill: parent
        outputName: window.screen?.name ?? ""
        status: readings
        preview: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: window.closePopup()
    }
}
