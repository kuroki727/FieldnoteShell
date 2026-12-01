import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services" as Services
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
    Image {
        anchors.fill: parent
        source: Services.State.wallpaper ? "file://" + Services.State.wallpaper : Services.State.defaultWallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.max(screen?.width ?? 1920, 1920)
        onStatusChanged: {
            if (status === Image.Error && Services.State.wallpaper && Services.State.panelError === "")
                Services.State.panelError = "Could not read the wallpaper image";
            else if (status === Image.Ready && Services.State.panelError === "Could not read the wallpaper image")
                Services.State.panelError = "";
        }
    }
}
