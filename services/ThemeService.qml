pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../themes"
import "." as Local

Singleton {
    id: service

    readonly property string directory: {
        const base = Quickshell.env("XDG_STATE_HOME") || "";
        return (base.startsWith("/") ? base : Quickshell.env("HOME") + "/.local/state") + "/fieldnote/theme";
    }
    readonly property string bridge: decodeURIComponent(Qt.resolvedUrl("../scripts/chroma-theme").toString().slice(7))
    readonly property var defaults: ({
        mode: "preset", style: "field-notes",
        preset: ["field-notes", "foggy-morning", "evergreen", "roadside-night", "old-paper"][Local.State.theme] || "field-notes",
        custom: ["#191916", "#24241F", "#E1D9C8", "#929B7C"],
        saturation: 50, warmth: 50, brightness: 50, contrast: 50, intensity: 50,
        automatic: true, animate: true, duration: 350,
        hyprland: false, terminal: false, lock: false, gtk: false, fuzzel: false, btop: false, obsidian: false, telegram: false, telegramWallpaper: true, neovim: false
    })
    readonly property var active: current ?? previous
    readonly property var settings: active?.settings ?? defaults
    readonly property string name: active?.palette?.name ?? Theme.names[Local.State.theme] ?? Theme.names[0]
    readonly property string wallpaper: Local.State.wallpaper
    readonly property bool generating: job?.action === "render"
    readonly property bool applying: job?.action === "commit" || job?.action === "apply" || job?.action === "btop-sync" || job?.action === "obsidian-sync"
        || job?.action === "telegram-sync" || job?.action === "telegram-wallpaper-sync" || job?.action === "neovim-sync"
    readonly property bool busy: process.running || job !== null
    property bool neovimAvailable: false
    property string neovimUnavailableReason: ""
    property bool btopAvailable: false
    property bool obsidianAvailable: false
    property string obsidianUnavailableReason: ""
    readonly property bool telegramAvailable: telegramThemePath !== ""
    property string telegramThemePath: ""
    property string telegramUnavailableReason: ""
    property var current: null
    property var previous: null
    property var catalog: ({})
    property var preview: null
    property bool lockOnly: false
    property var observed: null
    property bool initialStateRead: false
    property bool bootstrapAttempted: false
    property string error: ""
    property var job: null
    property var pending: null
    signal reported(string message)
    signal operationFinished(string action, bool ok)

    // Palette documents are replaced as a unit. The renderer never receives
    // individual changes to the keys of an already accepted document.
    readonly property var keys: ("background backgroundAlt surface surfaceAlt surfaceElevated surfaceHover surfacePressed "
        + "foreground foregroundSecondary foregroundMuted foregroundDisabled accent accentHover accentPressed accentMuted "
        + "accentForeground accentSecondary border borderSubtle borderFocused selection selectionForeground success warning error info "
        + "shadow overlay scrim workspaceActive workspaceInactive notificationUnread switchActive switchInactive slider progress "
        + "listSelected windowActive windowInactive lockForeground lockWarning lockError lockBorder").split(" ")

    function configure(forLock = false) {
        lockOnly = forLock;
        Theme.themeDuration = Qt.binding(() => settings.animate && !lockOnly ? settings.duration : 0);
        Theme.semantic = Qt.binding(() => active?.palette?.colors ?? null);
    }

    function bootstrap() {
        if (bootstrapAttempted || !initialStateRead || !Local.State.wallpaperSettingsReady || busy) return;
        bootstrapAttempted = true;
        if (active) {
            if (settings.telegram && settings.telegramWallpaper)
                run("telegram-sync", JSON.stringify({enabled: true, wallpaper}), undefined, false, true);
            return;
        }
        if (Local.State.chroma) return;
        run("apply", JSON.stringify({settings, wallpaper}), undefined, false, true);
    }

    function valid(palette) {
        return palette?.version === 1 && typeof palette.name === "string"
            && Array.isArray(palette.ansi) && palette.ansi.length === 16 && palette.ansi.every(validColor)
            && keys.every(key => validColor(palette.colors?.[key]));
    }

    function validColor(value) {
        return typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value);
    }

    function decode(text) {
        try {
            const value = JSON.parse(text);
            if (value.settings) value.settings = Object.assign({btop: false, obsidian: false, telegram: false, telegramWallpaper: true, neovim: false}, value.settings);
            if (valid(value.palette) && value.settings && typeof value.wallpaper === "string"
                    && Object.keys(defaults).every(key => typeof value.settings[key] === typeof defaults[key])
                    && Array.isArray(value.settings.custom) && value.settings.custom.length === 4
                    && value.settings.custom.every(validColor)) return value;
        } catch (_) {}
        return null;
    }

    function report(message) {
        error = message;
        if (message) reported(message);
    }

    function run(action, argument, done, replace = false, quiet = false) {
        const next = {action, argument, done, quiet};
        if (busy) {
            if (replace) {
                pending = next;
                return true;
            }
            return false;
        }
        error = "";
        job = next;
        process.command = argument === undefined ? [bridge, action] : [bridge, action, argument];
        process.running = true;
        launchWatchdog.restart();
        return true;
    }

    function complete(code) {
        const finished = job;
        job = null;
        const next = pending;
        pending = null;
        if (next && finished?.action === "render") {
            run(next.action, next.argument, next.done, true, next.quiet);
            return;
        }
        let value = null;
        if (code !== 0) {
            if (!finished?.quiet) report(stderr.text.trim() || qsTr("Chroma could not complete the request."));
        } else {
            try {
                value = stdout.text.trim() ? JSON.parse(stdout.text) : null;
                if (value?.document && valid(value.document.palette)) current = value.document;
                if (value?.warnings?.length) report(value.warnings.join("\n"));
            } catch (_) {
                code = 1;
                report(qsTr("Chroma returned an invalid palette."));
            }
        }
        if (observed) {
            if (!value?.document) current = observed;
            observed = null;
        }
        finished?.done?.(code === 0, value);
        if (finished) operationFinished(finished.action, code === 0);
        if (next && !busy) run(next.action, next.argument, next.done, true, next.quiet);

    }

    function checkNeovim() {
        neovimProbe.running = true;
    }

    function syncNeovim(enabled) {
        return run("neovim-sync", JSON.stringify(enabled), () => checkNeovim());
    }

    function checkBtop() {
        btopProbe.running = true;
    }

    function checkObsidian() {
        obsidianProbe.running = true;
    }

    function syncObsidian(enabled) {
        return run("obsidian-sync", JSON.stringify(enabled), () => checkObsidian());
    }

    function checkTelegram() {
        telegramProbe.running = true;
    }

    function syncTelegram(enabled) {
        return run("telegram-sync", JSON.stringify({enabled, wallpaper}), () => checkTelegram());
    }

    function syncTelegramWallpaper(enabled) {
        return run("telegram-wallpaper-sync", JSON.stringify({enabled, wallpaper}));
    }

    function syncBtop(enabled) {
        return run("btop-sync", JSON.stringify(enabled));
    }

    function loadCatalog() {
        if (Object.keys(catalog).length) return;
        run("catalog", undefined, (ok, result) => { if (ok) catalog = result; });
    }

    function previewWallpaper(path, done) {
        const payload = JSON.stringify({settings, wallpaper: settings.automatic ? path : wallpaper});
        if ((!settings.automatic || settings.mode === "preset" || settings.mode === "custom") && active) {
            preview = active.palette;
            done(preview);
            return;
        }
        run("render", payload, (ok, result) => {
            preview = ok && valid(result) ? result : null;
            done(preview);
        });
    }

    function renderWallpaper(path, done) {
        const automatic = settings.automatic && ["dynamic", "hybrid"].includes(settings.mode);
        const payload = JSON.stringify({settings, wallpaper: path});
        if (!automatic) {
            if (active) done(active.palette);
            else done(null);
            return;
        }
        if (!run("render", payload, (ok, palette) => done(ok && valid(palette) ? palette : null), true))
            done(null);
    }

    function commitWallpaper(path, palette, done) {
        if (!palette) { done(true); return; }
        if (!run("commit", JSON.stringify({settings, wallpaper: path, palette}), done, true))
            done(false);
    }

    function apply(prefs, done) {
        return run("apply", JSON.stringify({settings: prefs, wallpaper}), done);
    }

    FileView {
        path: service.directory + "/previous.json"
        watchChanges: !service.lockOnly
        printErrors: false
        onFileChanged: reload()
        onLoaded: service.previous = service.decode(text()) ?? service.previous
    }

    FileView {
        path: service.directory + "/active.json"
        watchChanges: !service.lockOnly
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const document = service.decode(text());
            if (document) {
                if (service.applying) service.observed = document;
                else service.current = document;
            }
            service.initialStateRead = true;
        }
        onLoadFailed: service.initialStateRead = true
    }

    Process {
        id: neovimProbe
        command: [service.bridge, "neovim-available"]
        stdout: StdioCollector { id: neovimProbeOutput }
        onExited: code => {
            service.neovimAvailable = false;
            service.neovimUnavailableReason = "";
            if (code !== 0) return;
            try {
                const status = JSON.parse(neovimProbeOutput.text);
                service.neovimAvailable = status.available === true;
                service.neovimUnavailableReason = status.reason ?? "";
            } catch (_) {}
        }
    }

    Process {
        id: btopProbe
        command: [service.bridge, "btop-available"]
        stdout: StdioCollector { id: btopProbeOutput }
        onExited: code => service.btopAvailable = code === 0 && btopProbeOutput.text.trim() === "true"
    }

    Process {
        id: obsidianProbe
        command: [service.bridge, "obsidian-available"]
        stdout: StdioCollector { id: obsidianProbeOutput }
        onExited: code => {
            service.obsidianAvailable = false;
            service.obsidianUnavailableReason = "";
            if (code !== 0) return;
            try {
                const status = JSON.parse(obsidianProbeOutput.text);
                service.obsidianAvailable = status.available === true;
                service.obsidianUnavailableReason = status.reason ?? "";
            } catch (_) {}
        }
    }

    Process {
        id: telegramProbe
        command: [service.bridge, "telegram-available"]
        stdout: StdioCollector { id: telegramProbeOutput }
        onExited: code => {
            service.telegramThemePath = "";
            service.telegramUnavailableReason = "";
            if (code !== 0) return;
            try {
                const status = JSON.parse(telegramProbeOutput.text);
                service.telegramThemePath = status.path ?? "";
                service.telegramUnavailableReason = status.reason ?? "";
            } catch (_) {}
        }
    }

    Process {
        id: process
        stdout: StdioCollector { id: stdout }
        stderr: StdioCollector { id: stderr }
        onExited: code => Qt.callLater(service.complete, code)
        onStarted: launchWatchdog.stop()
    }

    Timer {
        id: launchWatchdog
        interval: 100
        onTriggered: if (!process.running && service.job) service.complete(1)
    }
}
