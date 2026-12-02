import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../components" as C
import "../../themes"

ColumnLayout {
    id: pack
    required property var device
    required property bool tlpActive
    property alias writing: writer.running
    property bool confirming: false
    property bool editing: false
    property string errorMessage: ""
    readonly property string name: device.nativePath.split("/").pop()
    readonly property string base: "/sys/class/power_supply/" + name + "/"
    readonly property string startValue: startFile.text().trim()
    readonly property string stopValue: stopFile.text().trim()
    readonly property bool thresholds: /^BAT[01]$/.test(name) && /^\d+$/.test(startValue) && /^\d+$/.test(stopValue)
    readonly property bool valuesValid: start.acceptableInput && stop.acceptableInput && Number(start.text) < Number(stop.text)
    readonly property var details: {
        const fields = {};
        for (const line of info.text().split("\n")) {
            const separator = line.indexOf("=");
            if (separator > 0) fields[line.slice(0, separator)] = line.slice(separator + 1);
        }
        return fields;
    }
    readonly property real factoryEnergy: Number(details.POWER_SUPPLY_ENERGY_FULL_DESIGN ?? 0) / 1000000
    spacing: 5

    function refreshThresholds() { startFile.reload(); stopFile.reload(); }
    function minutes(seconds) {
        const total = Math.ceil(seconds / 60);
        return total >= 60 ? qsTr("%1 h %2 min").arg(Math.floor(total / 60)).arg(total % 60) : qsTr("%1 min").arg(total);
    }
    function stateLabel() {
        switch (device.state) {
        case UPowerDeviceState.Charging: return qsTr("Charging");
        case UPowerDeviceState.Discharging: return qsTr("Discharging");
        case UPowerDeviceState.FullyCharged: return qsTr("Fully charged");
        case UPowerDeviceState.Empty: return qsTr("Empty");
        default: return qsTr("Not charging");
        }
    }

    FileView { id: info; path: pack.base + "uevent"; printErrors: false; watchChanges: true; onFileChanged: reload() }
    FileView { id: startFile; path: pack.base + "charge_control_start_threshold"; printErrors: false; watchChanges: true; onFileChanged: reload() }
    FileView { id: stopFile; path: pack.base + "charge_control_end_threshold"; printErrors: false; watchChanges: true; onFileChanged: reload() }
    Process {
        id: writer
        stderr: StdioCollector { id: reply }
        onExited: code => {
            pack.refreshThresholds();
            pack.editing = false;
            pack.errorMessage = code === 0 ? "" : (reply.text.trim().split("\n").pop() || qsTr("Could not save thresholds"));
        }
    }

    RowLayout {
        Layout.fillWidth: true
        C.Label { text: pack.name; font.family: Theme.mono; font.weight: Theme.headingWeight }
        C.Label { Layout.fillWidth: true; text: pack.stateLabel(); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Label {
            text: Math.round(pack.device.percentage * 100) + "%"
            font.pixelSize: Theme.numericSize
            font.weight: Theme.headingWeight
            color: Theme.moss
            font.family: Theme.mono
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 4
        radius: 2
        color: Theme.border
        Rectangle { width: parent.width * pack.device.percentage; height: parent.height; radius: 2; color: Theme.moss }
    }
    C.Label {
        visible: text !== ""
        Layout.fillWidth: true
        text: pack.device.state === UPowerDeviceState.Charging && pack.device.timeToFull > 0
            ? qsTr("%1 until full").arg(pack.minutes(pack.device.timeToFull))
            : pack.device.state === UPowerDeviceState.Discharging && pack.device.timeToEmpty > 0
                ? qsTr("%1 remaining").arg(pack.minutes(pack.device.timeToEmpty)) : ""
        color: Theme.secondary
        font.pixelSize: Theme.secondarySize
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 4
        columnSpacing: 8

        C.Label { text: qsTr("Charge / full / design"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: pack.device.energy.toFixed(1) + " / " + pack.device.energyCapacity.toFixed(1)
                  + " / " + (pack.factoryEnergy > 0 ? pack.factoryEnergy.toFixed(1) : "—") + " Wh"
            color: Theme.secondary
            font.family: Theme.mono
            font.pixelSize: Theme.captionSize
        }
        C.Label { text: qsTr("Health / cycles"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: (pack.device.healthSupported ? Math.round(pack.device.healthPercentage) + "%" : "—")
                  + " / " + (pack.details.POWER_SUPPLY_CYCLE_COUNT ?? "—")
            color: Theme.secondary
            font.family: Theme.mono
            font.pixelSize: Theme.captionSize
        }
        C.Label { text: qsTr("Power"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: (Number(pack.details.POWER_SUPPLY_POWER_NOW ?? (pack.device.changeRate * 1000000)) / 1000000).toFixed(1) + " W"
            color: Theme.secondary
            font.family: Theme.mono
            font.pixelSize: Theme.captionSize
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: pack.thresholds && !pack.editing

        C.Label {
            Layout.fillWidth: true
            text: qsTr("Charge limits") + "   " + pack.startValue + "–" + pack.stopValue + "%"
            color: Theme.secondary
            font.pixelSize: Theme.secondarySize
        }
        C.Action {
            text: qsTr("Edit")
            enabled: !pack.tlpActive
            onClicked: {
                start.text = pack.startValue;
                stop.text = pack.stopValue;
                pack.errorMessage = "";
                pack.editing = true;
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: pack.editing && !pack.confirming
        C.Label { text: qsTr("Start"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Field {
            id: start
            Layout.preferredWidth: 42
            Accessible.name: qsTr("Start threshold")
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 99 }
            maximumLength: 2
        }
        C.Label { text: qsTr("Stop"); color: Theme.secondary; font.pixelSize: Theme.secondarySize }
        C.Field {
            id: stop
            Layout.preferredWidth: 46
            Accessible.name: qsTr("Stop threshold")
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 1; top: 100 }
            maximumLength: 3
        }
        Item { Layout.fillWidth: true }
        C.Action { text: qsTr("Cancel"); enabled: !writer.running; onClicked: pack.editing = false }
        C.Action {
            text: qsTr("Review")
            enabled: pack.valuesValid && !writer.running && !pack.tlpActive
                && (Number(start.text) !== Number(pack.startValue) || Number(stop.text) !== Number(pack.stopValue))
            onClicked: pack.confirming = true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: pack.confirming
        C.Label {
            Layout.fillWidth: true
            text: qsTr("Use %1–%2% on %3?").arg(start.text).arg(stop.text).arg(pack.name)
            font.pixelSize: Theme.secondarySize
        }
        C.Action { text: qsTr("Back"); onClicked: pack.confirming = false }
        C.Action {
            text: qsTr("Apply")
            enabled: pack.valuesValid && !writer.running && !pack.tlpActive
            onClicked: {
                writer.command = [Quickshell.shellPath("scripts/battery-thresholds"), pack.name,
                    String(Number(start.text)), String(Number(stop.text)), pack.startValue, pack.stopValue];
                writer.running = true;
                pack.confirming = false;
            }
        }
    }
    C.Label {
        Layout.fillWidth: true
        visible: writer.running || pack.errorMessage !== ""
        text: writer.running ? qsTr("Waiting for authorization…") : pack.errorMessage
        wrapMode: Text.Wrap
        color: writer.running ? Theme.secondary : Theme.error
        font.pixelSize: Theme.secondarySize
    }
}
