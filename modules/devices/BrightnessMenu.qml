import QtQuick
import QtQuick.Layouts
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.DevicePopup {
    id: menu
    preferredWidth: 250
    holdOpen: level.pressed || Services.System.brightnessBusy

    C.MenuHeader {
        title: qsTr("Brightness")
        glyph: "display-brightness-symbolic"
        status: qsTr("Built-in display")
    }
    RowLayout {
        Layout.fillWidth: true
        C.Level {
            id: level
            Layout.fillWidth: true
            Accessible.name: qsTr("Brightness")
            enabled: Services.System.backlightAvailable
            property bool dragChanged: false
            value: Services.System.brightnessPercent / 100
            onMoved: {
                menu.activity();
                if (pressed) dragChanged = true;
                else Services.System.updateBrightness(value * 100);
            }
            onPressedChanged: {
                if (!pressed && dragChanged) {
                    dragChanged = false;
                    Services.System.updateBrightness(value * 100);
                }
            }
        }
        C.Label {
            Layout.preferredWidth: 39
            horizontalAlignment: Text.AlignRight
            text: Math.round(level.value * 100) + "%"
            color: Theme.secondary
            font.pixelSize: Theme.secondarySize
        }
    }
    C.Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: Services.System.brightnessError
        color: Theme.error
        font.pixelSize: Theme.secondarySize
        wrapMode: Text.Wrap
    }
}
