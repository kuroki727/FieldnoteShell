//@ pragma IconTheme Adwaita
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "components" as C
import "themes"
import "services" as Services
import "modules"
import "modules/bar"
import "modules/dashboard"
import "modules/launcher"
import "modules/notifications"
import "modules/osd"
import "modules/powermenu"
import "modules/settings"

ShellRoot {
    id: shell
    readonly property bool live: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    readonly property bool testing: Quickshell.env("FIELDNOTE_TEST") === "1"
    readonly property var activeScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0] ?? null
    readonly property var overlayScreen: Quickshell.screens.includes(Services.State.screen) ? Services.State.screen : activeScreen
    Component.onCompleted: {
        Theme.index = Qt.binding(() => Services.State.theme);
        Theme.reducedMotion = Qt.binding(() => Services.State.reducedMotion);
    }
    FileView {
        path: Services.State.chroma.startsWith("/") ? Services.State.chroma : ""
        printErrors: false
        watchChanges: true
        onLoaded: Theme.importChroma(text())
        onLoadFailed: Theme.chromaPalette = null
        onFileChanged: reload()
        onPathChanged: Theme.chromaPalette = null
    }
    IpcHandler {
        target: "fieldnote"
        function toggle(view: string): void { Services.State.toggle(view, shell.activeScreen); }
        function reload(): void { Quickshell.reload(false); }
        function status(): string { return "Fieldnote · " + (Theme.chromaPalette ? "Chroma" : Theme.names[Theme.index]) + " · " + (Services.State.view || "idle"); }
    }
    Variants {
        model: shell.live || shell.testing ? Quickshell.screens : []
        Wallpaper {}
    }
    Variants {
        model: Services.State.panel && (shell.live || shell.testing) ? Quickshell.screens : []
        Bar {}
    }
    Loader {
        id: notificationService
        active: shell.live || shell.testing
        sourceComponent: NotificationBus {}
    }
    Loader {
        active: notificationService.item && notificationService.item.toasts.length > 0 && Services.State.view === ""
        sourceComponent: Toasts { bus: notificationService.item; screen: shell.activeScreen }
    }
    Loader {
        active: (shell.live || shell.testing) && Services.System.osd !== ""
        sourceComponent: Osd { screen: shell.activeScreen }
    }
    Loader {
        active: Services.State.view !== "" && shell.overlayScreen !== null
        sourceComponent: ({
            dashboard: dashboard, launcher: launcher, notifications: archive,
            power: power, settings: settings, calendar: calendar
        })[Services.State.view] ?? null
    }
    Component { id: dashboard; Dashboard { screen: shell.overlayScreen } }
    Component { id: calendar; Dashboard { screen: shell.overlayScreen; calendarOnly: true } }
    Component { id: launcher; Launcher { screen: shell.overlayScreen } }
    Component { id: power; PowerMenu { screen: shell.overlayScreen } }
    Component { id: settings; Settings { screen: shell.overlayScreen } }
    Component { id: archive; Archive { bus: notificationService.item; screen: shell.overlayScreen } }
}
