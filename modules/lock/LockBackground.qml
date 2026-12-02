import QtQuick
import "../../themes"
import Quickshell
import Quickshell.Io
import "../../services" as Services

Item {
    id: backdrop
    required property string outputName
    required property bool reducedMotion
    readonly property string wallpaper: Services.State.wallpaperFor(outputName)
        || Quickshell.shellPath("assets/local/wallpaper.png")
    readonly property int renderWidth: Math.max(1, Math.round(width * Math.min(0.5, 1920 / Math.max(width, height))))
    readonly property int renderHeight: Math.max(1, Math.round(height * Math.min(0.5, 1920 / Math.max(width, height))))
    property int revision: 0
    readonly property string requestKey: JSON.stringify([wallpaper, renderWidth, renderHeight, revision])
    property string renderedPath: ""

    function render() {
        if (blur.running || width <= 0 || height <= 0) return;
        blur.request = requestKey;
        blur.command = [Quickshell.shellPath("scripts/lock-background"),
            wallpaper, String(renderWidth), String(renderHeight)];
        blur.running = true;
    }

    onRequestKeyChanged: {
        renderedPath = "";
        Qt.callLater(render);
    }
    Component.onCompleted: Qt.callLater(render)

    FileView {
        path: backdrop.wallpaper
        preload: false
        watchChanges: true
        printErrors: false
        onFileChanged: backdrop.revision++
    }
    Process {
        id: blur
        property string request: ""
        stdout: StdioCollector { id: result }
        onExited: code => {
            if (request !== backdrop.requestKey) {
                Qt.callLater(backdrop.render);
            } else if (code === 0 && result.text.trim().startsWith("/")) {
                backdrop.renderedPath = result.text.trim();
            }
        }
    }

    Image {
        anchors.fill: parent
        source: blurred.opacity < 1 ? Services.State.fileUrl(backdrop.wallpaper) + "#" + backdrop.revision : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(backdrop.renderWidth * 2, backdrop.renderHeight * 2)
        autoTransform: true
        cache: false
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: backdrop.reducedMotion ? 0 : 150; easing.type: Easing.OutCubic }
        }
    }
    Image {
        id: blurred
        anchors.fill: parent
        source: backdrop.renderedPath ? Services.State.fileUrl(backdrop.renderedPath) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            enabled: blurred.source.toString() !== ""
            NumberAnimation { duration: backdrop.reducedMotion ? 0 : 360; easing.type: Easing.OutCubic }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, Theme.semantic ? 0.76 : 0.25)
    }
}
