pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth

Singleton {
    id: system
    readonly property var output: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var microphone: Pipewire.defaultAudioSource?.audio ?? null
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    readonly property bool wifi: Networking.wifiEnabled
    readonly property string network: wifi ? "Wi-Fi on" : "Wi-Fi off"
    readonly property int brightness: Number(luminance.text().trim())
    readonly property int maxBrightness: Number(brightnessLimit.text().trim())
    property string layout: "—"
    property string osd: ""
    property real osdValue: -1
    property bool nightLight: false
    property string nightError: ""

    function command(args) { Quickshell.execDetached(args); }
    function action(...args) { command([Qt.resolvedUrl("../scripts/fieldnote").toString().replace("file://", ""), ...args]); }
    function switchWorkspace(n) {
        Hyprland.dispatch("hl.dsp.focus({workspace = \"" + n + "\"})");
    }
    function toggleWifi() { Networking.wifiEnabled = !wifi; }
    function toggleBluetooth() { if (bluetooth) bluetooth.enabled = !bluetooth.enabled; }
    function updateBrightness(value) {
        command(["brightnessctl", "-q", "-c", "backlight", "-n", "1", "set", Math.round(value) + "%"]);
    }
    function showOsd(label, value) {
        osdValue = value;
        osd = label;
        dismiss.restart();
    }
    function layoutName(value) {
        if (!value) return "—";
        if (/russian/i.test(value)) return "RU";
        if (/english/i.test(value)) return "EN";
        return value;
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(node => node !== null) }
    Connections {
        target: system.output
        function onVolumeChanged() { system.showOsd("Volume", system.output.volume); }
        function onMutedChanged() { system.showOsd(system.output.muted ? "Sound muted" : "Sound", system.output.muted ? -1 : system.output.volume); }
    }
    Connections {
        target: system.microphone
        function onMutedChanged() { system.showOsd(system.microphone.muted ? "Microphone muted" : "Microphone on", -1); }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") system.layout = system.layoutName(event.parse(2)[1]);
        }
    }
    Process {
        running: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { system.layout = system.layoutName(JSON.parse(text).keyboards.find(keyboard => keyboard.main)?.active_keymap); }
                catch (error) { console.warn("Fieldnote keyboard:", error); }
            }
        }
    }
    Process {
        running: system.nightLight
        command: ["gammastep", "-m", "wayland", "-O", "4000"]
        onExited: code => { if (code !== 0 && system.nightLight) system.nightError = "Night Light unavailable"; system.nightLight = false; }
        onStarted: system.nightError = ""
    }
    FileView { id: brightnessLimit; path: "/sys/class/backlight/intel_backlight/max_brightness"; printErrors: false }
    FileView {
        id: luminance
        path: "/sys/class/backlight/intel_backlight/brightness"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (system.maxBrightness > 0 && ready.running === false && previous >= 0 && previous !== system.brightness)
                system.showOsd("Brightness", system.brightness / system.maxBrightness);
            previous = system.brightness;
        }
        property int previous: -1
    }
    Timer { id: ready; running: true; interval: 2000 }
    Timer { id: dismiss; interval: 1700; onTriggered: system.osd = "" }
}
