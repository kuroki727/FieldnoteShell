import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../components" as C
import "../../themes"

Rectangle {
    id: view
    required property string outputName
    required property var status
    property bool preview: false
    property bool secure: false
    property bool busy: false
    property string errorText: ""
    property bool rejected: false
    signal submitted(string secret)
    signal refreshKeyboard()

    readonly property color foreground: Theme.lockForeground
    readonly property color mutedText: Theme.lockForeground
    readonly property color warmError: Theme.lockError
    readonly property bool compact: width < 600 || height < 540
    property real entrance: 0
    color: Theme.scrim
    focus: true

    function handleCapsLock(event) {
        if (event.key !== Qt.Key_CapsLock || event.isAutoRepeat) return;
        refreshKeyboard();
        event.accepted = true;
    }

    function reveal(start, finish) {
        const value = Math.max(0, Math.min(1, (entrance - start) / (finish - start)));
        return 1 - Math.pow(1 - value, 3);
    }

    NumberAnimation on entrance { from: 0; to: 1; duration: Theme.lockEnterDuration }
    onRejectedChanged: {
        if (rejected && !Theme.reducedMotion) shake.restart();
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    LockBackground { anchors.fill: parent; outputName: view.outputName; reducedMotion: Theme.reducedMotion }

    Item {
        anchors.fill: parent

        C.Label {
            visible: view.preview
            anchors { top: parent.top; left: parent.left; margins: Theme.insetLarge }
            text: qsTr("Visual preview · Session unlocked")
            font.pixelSize: Theme.secondarySize
            color: view.mutedText
        }

        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * (view.compact ? 0.13 : 0.20)
            width: parent.width
            spacing: 9

            C.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatTime(clock.date, "HH:mm")
                font.family: Theme.clockFamily
                font.pixelSize: view.compact ? Theme.lockClockCompactSize : Theme.lockClockSize
                font.weight: Theme.clockWeight
                lineHeight: Theme.compactLeading
                color: view.foreground
                opacity: view.reveal(0, 0.77)
                transform: Translate { y: 8 * (1 - view.reveal(0, 0.77)) }
            }
            C.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMMM")
                color: view.foreground
                font.pixelSize: Theme.headingSize
                opacity: view.reveal(0.17, 0.88)
            }
        }

        Item {
            id: form
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(parent.height * 0.51, 185)
            width: Math.max(0, Math.min(310, parent.width - Theme.insetLarge * 2))
            opacity: view.reveal(0.33, 1)

            C.Field {
                id: password
                width: parent.width
                height: 45
                echoMode: TextInput.Password
                passwordMaskDelay: 0
                maximumLength: 1024
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                enabled: view.secure && !view.busy && !view.preview
                placeholderText: qsTr("Password")
                Accessible.name: placeholderText
                horizontalAlignment: TextInput.AlignHCenter
                selectByMouse: false
                color: view.foreground
                placeholderTextColor: view.mutedText
                background: Rectangle {
                    radius: Theme.radius
                    color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.75)
                    border.width: Theme.stroke
                    border.color: view.rejected ? view.warmError
                        : password.activeFocus ? Theme.lockBorder : Theme.border
                    Behavior on border.color { ColorAnimation { duration: Theme.duration; easing.type: Theme.enterEasing } }
                }
                transform: Translate {
                    id: nudge
                    SequentialAnimation on x {
                        id: shake
                        running: false
                        NumberAnimation { to: -6; duration: 45 }
                        NumberAnimation { to: 5; duration: 55 }
                        NumberAnimation { to: -3; duration: 55 }
                        NumberAnimation { to: 0; duration: 55 }
                    }
                }
                Keys.onReleased: event => view.handleCapsLock(event)
                onEnabledChanged: {
                    if (enabled) forceActiveFocus();
                    else clear();
                }
                onActiveFocusChanged: if (!activeFocus) clear()
                Component.onCompleted: if (enabled) forceActiveFocus()
                onAccepted: {
                    if (!enabled || !length) return;
                    const secret = text;
                    clear();
                    view.submitted(secret);
                }
            }

            ColumnLayout {
                anchors { top: password.bottom; topMargin: Theme.inset; left: parent.left; right: parent.right }
                spacing: Theme.gapSmall

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.gap
                    C.Label {
                        text: view.status.layout
                        color: view.foreground
                        font.family: Theme.mono
                        font.pixelSize: Theme.secondarySize
                        Accessible.name: qsTr("Keyboard layout %1").arg(text)
                    }
                    C.Label {
                        visible: view.status.capsLock
                        text: qsTr("Caps Lock")
                        font.weight: Theme.headingWeight
                        color: view.warmError
                        font.pixelSize: Theme.secondarySize
                    }
                }
                C.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: view.errorText || (view.busy ? qsTr("Authenticating…") : "")
                    color: view.errorText ? view.warmError : view.mutedText
                    font.pixelSize: Theme.secondarySize
                }
            }
        }

        RowLayout {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.insetLarge * 2 }
            spacing: Theme.inset
            opacity: view.reveal(0.28, 1)

            C.Label {
                visible: view.status.battery?.isPresent ?? false
                text: visible ? qsTr("Battery %1%").arg(Math.round(view.status.battery.percentage * 100)) : ""
                color: view.mutedText
                font.pixelSize: Theme.secondarySize
            }
            C.Label {
                text: view.status.onBattery ? qsTr("On battery") : qsTr("AC connected")
                color: view.mutedText
                font.pixelSize: Theme.secondarySize
            }
        }
    }

    Keys.priority: Keys.BeforeItem
    Keys.onReleased: event => view.handleCapsLock(event)
}
