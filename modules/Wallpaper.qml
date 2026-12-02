import QtQuick
import Quickshell
import Quickshell.Wayland
import "wallpaper"
import "../themes"

PanelWindow {
    id: wallpaper
    required property var modelData
    screen: modelData
    anchors { left: true; top: true; right: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "fieldnote-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    color: Theme.ground
    mask: Region {}
    WallpaperScene {
        anchors.fill: parent
        outputName: wallpaper.modelData?.name ?? ""
    }
}
