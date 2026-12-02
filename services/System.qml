pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
import "ActiveWindow.js" as ActiveWindow

Singleton {
    id: system
    readonly property var output: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var microphone: Pipewire.defaultAudioSource?.audio ?? null
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    readonly property var wifiDevices: Networking.devices.values.filter(device => device.type === DeviceType.Wifi)
    readonly property var ethernetDevices: Networking.devices.values.filter(device => device.type === DeviceType.Wired)
    readonly property bool ethernetConnected: ethernetDevices.some(device => device.connected)
    readonly property bool ethernetConnecting: ethernetDevices.some(device => device.state === ConnectionState.Connecting)
    readonly property bool wifi: Networking.wifiEnabled
    readonly property bool wifiConnected: wifiDevices.some(device => device.connected)
    readonly property bool wifiConnecting: wifiDevices.some(device => device.state === ConnectionState.Connecting)
    readonly property bool wifiAllowed: Networking.wifiHardwareEnabled
    readonly property int brightness: Number(luminance.text().trim())
    readonly property int maxBrightness: Number(brightnessLimit.text().trim())
    readonly property bool internalDisplayActive: Quickshell.screens.some(screen => screen.name === "eDP-1")
    readonly property bool backlightAvailable: internalDisplayActive && maxBrightness > 0
    readonly property int brightnessPercent: maxBrightness > 0 ? Math.round(brightness / maxBrightness * 100) : 0
    readonly property bool brightnessBusy: brightnessChange.running
    property int pendingBrightness: -1
    property string brightnessError: ""
    property var focusedWindowAddress: undefined
    property string layout: "—"
    property bool receivedLayout: false
    property string osd: ""
    property real osdValue: -1
    property bool nightLight: false
    property bool nightAvailable: false
    readonly property bool nightBusy: nightChange.running
    property string nightError: ""
    readonly property bool audioRouteBusy: audioRoute.running
    property string audioRouteError: ""

    function command(args) { Quickshell.execDetached(args); }
    function action(...args) { command([Quickshell.shellPath("scripts/fieldnote"), ...args]); }
    function monitorFor(screen) {
        return screen ? Hyprland.monitors.values.find(monitor => monitor.name === screen.name) : null;
    }
    function activeWindowFor(monitor) {
        return ActiveWindow.forMonitor(monitor, focusedWindowAddress);
    }
    function refreshWorkspaceWindows() { Hyprland.refreshWorkspaces(); }
    function fullscreenOn(screen) {
        const monitor = monitorFor(screen);
        const specialId = monitor?.lastIpcObject?.specialWorkspace?.id;
        const special = specialId ? Hyprland.workspaces.values.find(workspace => workspace.id === specialId) : null;
        return [monitor?.activeWorkspace, special].some(workspace =>
            workspace?.toplevels.values.some(window => {
                const state = window.lastIpcObject?.fullscreen;
                return typeof state === "number" ? (state & 2) !== 0 : window.wayland?.fullscreen === true;
            }) ?? false);
    }
    function switchWorkspace(n) {
        Hyprland.dispatch("hl.dsp.focus({workspace = \"" + n + "\"})");
    }
    function changeAudioRoute(args) {
        if (audioRouteBusy) return;
        audioRouteError = "";
        audioRoute.command = args;
        audioRoute.running = true;
    }
    function toggleWifi() { Networking.wifiEnabled = !wifi; }
    function refreshNight() {
        if (!nightBusy && !nightProbe.running) nightProbe.running = true;
    }
    function toggleNight() {
        if (!nightAvailable || nightBusy) return;
        nightChange.command = ["hyprctl", "hyprsunset", ...(nightLight ? ["identity"] : ["temperature", "4000"])];
        nightChange.running = true;
    }
    function toggleBluetooth() { if (bluetooth) bluetooth.enabled = !bluetooth.enabled; }
    function updateBrightness(value) {
        if (!backlightAvailable) return;
        pendingBrightness = Math.round(Math.max(1, Math.min(100, value)));
        brightnessError = "";
        applyBrightness();
    }
    function stepBrightness(step) {
        if (step) updateBrightness((pendingBrightness >= 0 ? pendingBrightness : brightnessPercent) + step);
    }
    function applyBrightness() {
        if (pendingBrightness < 0 || !backlightAvailable || brightnessBusy) return;
        brightnessChange.requested = pendingBrightness;
        brightnessChange.command = ["brightnessctl", "-q", "-d", "intel_backlight", "set", pendingBrightness + "%"];
        brightnessChange.running = true;
    }
    onBacklightAvailableChanged: if (!backlightAvailable) pendingBrightness = -1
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
        function onVolumeChanged() { if (Pipewire.defaultAudioSink?.ready) system.showOsd("Volume", system.output.volume); }
        function onMutedChanged() { if (Pipewire.defaultAudioSink?.ready) system.showOsd(system.output.muted ? "Sound muted" : "Sound", system.output.muted ? -1 : system.output.volume); }
    }
    Connections {
        target: system.microphone
        function onVolumeChanged() { if (Pipewire.defaultAudioSource?.ready) system.showOsd("Microphone", system.microphone.volume); }
        function onMutedChanged() { if (Pipewire.defaultAudioSource?.ready) system.showOsd(system.microphone.muted ? "Microphone muted" : "Microphone on", -1); }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2") system.focusedWindowAddress = ActiveWindow.address(event.data);
            if (["activewindowv2", "workspacev2", "focusedmon", "openwindow", "closewindow", "movewindowv2",
                 "moveworkspacev2", "monitoraddedv2", "monitorremoved"].includes(event.name))
                Qt.callLater(system.refreshWorkspaceWindows);
            if (event.name === "fullscreen") Hyprland.refreshToplevels();
            if (event.name === "activespecialv2" || event.name === "moveworkspacev2") Hyprland.refreshMonitors();
            if (event.name === "activelayout") {
                system.receivedLayout = true;
                system.layout = system.layoutName(event.parse(2)[1]);
            }
        }
    }
    Process {
        running: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (system.receivedLayout) return;
                try { system.layout = system.layoutName(JSON.parse(text).keyboards.find(keyboard => keyboard.main)?.active_keymap); }
                catch (error) { console.warn("Fieldnote keyboard:", error); }
            }
        }
    }
    Process {
        id: audioRoute
        stderr: StdioCollector { id: routeReply }
        onExited: code => {
            if (code !== 0)
                system.audioRouteError = routeReply.text.trim().split("\n").pop() || qsTr("Could not change audio route");
        }
    }
    Process {
        id: nightProbe
        running: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        command: ["hyprctl", "hyprsunset", "identity", "get"]
        stdout: StdioCollector { id: nightIdentity }
        property bool retried: false
        onExited: code => {
            const identity = nightIdentity.text.trim();
            system.nightAvailable = code === 0 && (identity === "true" || identity === "false");
            if (system.nightAvailable) {
                system.nightLight = identity === "false";
            } else if (!retried) {
                retried = true;
                retryNight.start();
            }
        }
    }
    Timer { id: retryNight; interval: 1000; onTriggered: system.refreshNight() }
    Process {
        id: nightChange
        stdout: StdioCollector { id: nightReply }
        onExited: code => {
            const success = code === 0 && nightReply.text.trim() === "ok";
            system.nightError = success ? "" : qsTr("Night Light unavailable");
            if (success) system.nightLight = !system.nightLight;
        }
    }
    Process {
        id: brightnessChange
        property int requested: -1
        onExited: code => {
            luminance.reload();
            if (code !== 0) {
                system.pendingBrightness = -1;
                system.brightnessError = qsTr("Could not change built-in display brightness");
            } else if (system.pendingBrightness === requested) {
                system.pendingBrightness = -1;
            } else {
                Qt.callLater(system.applyBrightness);
            }
        }
    }
    FileView { id: brightnessLimit; path: "/sys/class/backlight/intel_backlight/max_brightness"; printErrors: false }
    FileView {
        id: luminance
        path: "/sys/class/backlight/intel_backlight/brightness"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (system.maxBrightness > 0 && previous >= 0 && previous !== system.brightness)
                system.showOsd("Brightness", system.brightness / system.maxBrightness);
            previous = system.brightness;
        }
        property int previous: -1
    }
    Timer { id: dismiss; interval: 1700; onTriggered: system.osd = "" }
}
