pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: state
    property alias chroma: preferences.chroma
    property alias theme: preferences.theme
    property alias reducedMotion: preferences.reducedMotion
    property alias panel: preferences.panel
    property alias city: preferences.city
    property alias wallpaper: preferences.wallpaper
    property alias dnd: preferences.dnd
    property alias favorites: preferences.favorites
    property alias recent: preferences.recent
    property string panelError: ""
    readonly property url defaultWallpaper: Qt.resolvedUrl("../assets/local/wallpaper.png")
    property string view: ""
    property var screen: null

    function toggle(name, output) {
        if (!["dashboard", "calendar", "launcher", "notifications", "power", "settings"].includes(name))
            return;
        const target = output ?? null;
        if (view === name && screen === target) {
            view = "";
        } else {
            screen = target;
            view = name;
        }
    }

    function record(appId) {
        recent = [appId, ...recent.filter(id => id !== appId)].slice(0, 24);
    }

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/fieldnote/settings.json"
        printErrors: false
        blockLoading: true
        blockWrites: true
        onAdapterUpdated: writeAdapter()
        onSaveFailed: error => state.panelError = "Could not save preferences (" + error + ")"
        JsonAdapter {
            id: preferences
            property string chroma: ""
            property int theme: 0
            property bool reducedMotion: false
            property bool panel: true
            property string city: ""
            property string wallpaper: ""
            property bool dnd: false
            property var favorites: []
            property var recent: []
        }
    }
}
