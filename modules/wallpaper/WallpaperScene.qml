import QtQuick
import Quickshell
import "../../services" as Services

Item {
    id: scene
    required property string outputName
    property var layers: []
    property Image front: null
    property Image incoming: null
    readonly property int decodeWidth: Quickshell.screens.reduce((width, screen) =>
        Math.max(width, screen.width), 1920)
    clip: true

    function prepare(url) {
        incoming = picture.createObject(scene, { pictureUrl: url, decodeWidth: decodeWidth, z: layers.length, heldOpacity: 0 });
    }

    function discardIncoming() {
        if (incoming) {
            incoming.destroy();
            incoming = null;
        }
    }

    function freeze() {
        if (!front) return;
        front.heldOpacity = front.opacity;
        front.heldScale = front.scale;
        front.driving = false;
    }

    function reveal() {
        front = incoming;
        incoming = null;
        layers = layers.concat(front);
        front.driving = true;
    }

    function settle() {
        if (!front) return;
        front.heldOpacity = 1;
        front.heldScale = 1;
        front.driving = false;
        for (const layer of layers) {
            if (layer !== front) layer.destroy();
        }
        front.z = 0;
        layers = [front];
    }

    function initialize() {
        if (front || !Services.State.wallpaperSettingsReady) return;
        front = picture.createObject(scene, { pictureUrl: Services.State.wallpaperUrl(outputName), decodeWidth: decodeWidth });
        layers = [front];
        WallpaperTransition.register(scene);
    }
    Connections {
        target: Services.State
        function onWallpaperSettingsReadyChanged() { Qt.callLater(scene.initialize); }
    }
    Component.onCompleted: initialize()
    Component.onDestruction: if (front) WallpaperTransition.unregister(scene)

    Component {
        id: picture
        Image {
            id: frame
            required property url pictureUrl
            required property int decodeWidth
            property bool driving: false
            property real heldOpacity: 1
            property real heldScale: 1
            anchors.fill: parent
            source: pictureUrl
            asynchronous: true
            sourceSize.width: decodeWidth
            fillMode: Image.PreserveAspectCrop
            opacity: driving ? WallpaperTransition.progress : heldOpacity
            scale: driving ? 1 + 0.035 * (1 - WallpaperTransition.progress) : heldScale
            onStatusChanged: if (scene.incoming === frame) WallpaperTransition.checkLater()
        }
    }
}
