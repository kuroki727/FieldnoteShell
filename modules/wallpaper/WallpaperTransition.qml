pragma Singleton
import QtQuick
import Quickshell
import "../../services" as Services
import "../../themes"

Scope {
    id: transition
    readonly property string imageError: qsTr("Could not read the wallpaper image")
    property var surfaces: []
    property var queued: null
    property var staged: null
    property int revision: 0
    property real progress: 1
    property bool interrupted: false
    property bool saving: false
    property bool committing: false
    signal applied(int requestId)

    function register(surface) {
        surfaces = surfaces.concat(surface);
        if (staged) surface.prepare(urlFor(staged, surface));
    }

    function unregister(surface) {
        surfaces = surfaces.filter(candidate => candidate && candidate !== surface);
        checkLater();
    }

    function urlFor(request, surface) {
        if (!request.persist) return Services.State.wallpaperUrl(surface.outputName);
        return request.path ? Services.State.fileUrl(request.path) : Services.State.defaultWallpaper;
    }

    function settingsChanged() {
        if (staged?.persist || queued?.persist) return;
        if (surfaces.some(surface => surface.front?.pictureUrl.toString()
                !== Services.State.wallpaperUrl(surface.outputName).toString()))
            request(Services.State.wallpaper, false);
    }

    function request(path, persist = true) {
        const id = ++revision;
        queued = { id, path, persist };
        if (committing) return id;
        for (const surface of surfaces) surface.discardIncoming();
        staged = null;
        // One interruption uses a third layer. Coalesce any further requests
        // until that blend finishes so memory stays bounded.
        prepareQueued();
        return id;
    }

    function prepareQueued() {
        if (committing || !queued || !Services.State.wallpaperSettingsReady || (interrupted && fade.running)) return;
        staged = queued;
        queued = null;
        const request = staged;
        for (const surface of surfaces) surface.prepare(urlFor(request, surface));
        if (request.persist) {
            Services.ThemeService.renderWallpaper(request.path, palette => {
                if (staged !== request) return;
                request.palette = palette;
                request.generated = true;
                checkLater();
            });
        }
        checkLater();
    }

    function checkLater() {
        Qt.callLater(checkReady);
    }

    function checkReady() {
        if (!staged || committing) return;
        if (surfaces.some(surface => surface.incoming?.status === Image.Error)) {
            for (const surface of surfaces) surface.discardIncoming();
            staged = null;
            Services.State.panelError = imageError;
            Services.ThemeService.report(imageError);
            return;
        }
        if (surfaces.some(surface => surface.incoming?.status !== Image.Ready)) return;

        const request = staged;
        if (request.persist && !request.generated) return;
        committing = true;
        Services.ThemeService.commitWallpaper(request.path, request.palette, () => {
            committing = false;
            reveal(request);
            prepareQueued();
        });
    }

    function reveal(request) {
        staged = null;
        interrupted = fade.running;
        fade.stop();
        for (const surface of surfaces) surface.freeze();
        progress = Theme.reducedMotion ? 1 : 0;
        for (const surface of surfaces) surface.reveal();
        if (request.persist) {
            saving = true;
            Services.State.applyWallpaper(request.path);
            saving = false;
        }
        if (Services.State.panelError === imageError) Services.State.panelError = "";
        applied(request.id);
        fade.start();
    }

    Connections {
        target: Services.State
        function onWallpaperSettingsReadyChanged() { Qt.callLater(transition.prepareQueued); }
        function onWallpaperChanged() {
            if (!transition.saving) Qt.callLater(transition.settingsChanged);
        }
        function onWallpapersByOutputChanged() {
            if (!transition.saving) Qt.callLater(transition.settingsChanged);
        }
    }

    NumberAnimation {
        id: fade
        target: transition
        property: "progress"
        to: 1
        duration: Theme.reducedMotion ? 0 : 650
        easing.type: Easing.OutCubic
        onFinished: {
            for (const surface of transition.surfaces) surface.settle();
            transition.interrupted = false;
            transition.prepareQueued();
        }
    }
}
