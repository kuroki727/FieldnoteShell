import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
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
        source: State.wallpaper ? "file://" + State.wallpaper : State.defaultWallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.max(screen?.width ?? 1920, 1920)
        onStatusChanged: {
            if (status === Image.Error && State.wallpaper && State.panelError === "")
                State.panelError = "Could not read the wallpaper image";
            else if (status === Image.Ready && State.panelError === "Could not read the wallpaper image")
                State.panelError = "";
        }
    }
}
