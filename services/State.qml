pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: state
    property alias chroma: preferences.chroma
    property alias theme: preferences.theme
    property alias reducedMotion: preferences.reducedMotion
    property alias popupTimeoutMs: preferences.popupTimeoutMs
    property alias panel: preferences.panel
    property alias interfaceFontFile: preferences.interfaceFontFile
    property bool wallpaperSettingsReady: false
    property alias wallpaper: preferences.wallpaper
    property alias wallpaperDirectory: preferences.wallpaperDirectory
    property alias wallpapersByOutput: preferences.wallpapersByOutput
    property alias dnd: preferences.dnd
    property alias favorites: preferences.favorites
    property alias recent: preferences.recent
    property string panelError: ""
    readonly property url defaultWallpaper: Qt.resolvedUrl("../assets/local/wallpaper.png")
    property string view: ""
    property var screen: null
    property real popupAnchor: -1
    property var panelWindows: []

    function registerPanel(panel) { panelWindows = panelWindows.concat(panel); }
    function unregisterPanel(panel) { panelWindows = panelWindows.filter(candidate => candidate && candidate !== panel); }

    function toggle(name, output, anchor = -1) {
        if (!["calendar", "launcher", "notifications", "power", "battery", "wallpaper", "wifi", "bluetooth", "ethernet", "audio", "brightness", "lock-preview", "appearance"].includes(name))
            return;
        const target = output ?? null;
        if (view === name && screen === target) {
            view = "";
        } else {
            screen = target;
            popupAnchor = anchor;
            view = name;
        }
    }

    function wallpaperFor(output) {
        return (wallpapersByOutput && wallpapersByOutput[output]) || wallpaper;
    }

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function wallpaperUrl(output) {
        const path = wallpaperFor(output);
        return path ? fileUrl(path) : defaultWallpaper;
    }

    function applyWallpaper(path) {
        wallpapersByOutput = {};
        wallpaper = path;
    }

    function record(appId) {
        recent = [appId, ...recent.filter(id => id !== appId)].slice(0, 24);
    }

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/fieldnote/settings.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: state.wallpaperSettingsReady = true
        onLoadFailed: state.wallpaperSettingsReady = true
        blockLoading: true
        blockWrites: true
        onAdapterUpdated: writeAdapter()
        onSaveFailed: error => state.panelError = "Could not save preferences (" + error + ")"
        JsonAdapter {
            id: preferences
            property string chroma: ""
            property int theme: 0
            property bool reducedMotion: false
            property int popupTimeoutMs: 10000
            property bool panel: true
            property string interfaceFontFile: ""
            property string wallpaper: ""
            property string wallpaperDirectory: "Pictures/wallpapers"
            property var wallpapersByOutput: ({})
            property bool dnd: false
            property var favorites: []
            property var recent: []
        }
    }
}
