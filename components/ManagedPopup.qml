import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../services" as Services
import "../themes"

Overlay {
    id: popup
    property bool timed: true
    property int closeDuration: Theme.reducedMotion ? 0 : 160
    property bool holdOpen: false
    property bool closing: false
    property bool externalDialog: false
    readonly property real anchorX: Services.State.popupAnchor
    anchors.left: anchorX >= 0
    margins.left: Math.max(8, Math.min((screen?.width ?? implicitWidth + 16) - implicitWidth - 8,
                                       anchorX - implicitWidth / 2))
    keyboard: !closing && !externalDialog
    mask: closing ? emptyMask : null
    property Region emptyMask: Region {}

    function closePopup() {
        if (closing || externalDialog) return;
        closing = true;
        enter.stop();
        exit.start();
    }

    function activity() {
        if (idle.running) idle.restart();
    }

    HyprlandFocusGrab {
        windows: [popup].concat(Services.State.panelWindows.filter(panel => panel?.visible))
        active: !popup.closing && !popup.externalDialog
        onCleared: popup.closePopup()
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "workspacev2") popup.closePopup();
        }
    }
    HoverHandler { id: pointer }
    Timer {
        id: idle
        interval: Math.max(1000, Services.State.popupTimeoutMs)
        running: popup.timed && !popup.closing && !popup.holdOpen && !pointer.hovered
        onTriggered: popup.closePopup()
    }
    NumberAnimation {
        id: enter
        target: popup
        property: "surfaceOpacity"
        from: 0.72
        to: 1
        duration: Theme.enterDuration
        easing.type: Theme.enterEasing
    }
    NumberAnimation {
        id: exit
        target: popup
        property: "surfaceOpacity"
        to: 0
        duration: popup.closeDuration
        easing.type: Theme.exitEasing
        onFinished: Services.State.view = ""
    }
    Component.onCompleted: Qt.callLater(() => { if (!closing) enter.start(); })
}
