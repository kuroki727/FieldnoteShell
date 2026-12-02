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
import "modules/battery"
import "modules/wallpaper"
import "modules/dashboard"
import "modules/devices"
import "modules/launcher"
import "modules/lock"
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
    readonly property var overlayScreen: Quickshell.screens.includes(Services.State.screen) ? Services.State.screen : null
    readonly property bool panelPopupBlocked: Services.State.popupAnchor >= 0
        && overlayScreen !== null && Services.System.fullscreenOn(overlayScreen)
    onPanelPopupBlockedChanged: if (panelPopupBlocked) Services.State.view = ""
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!Quickshell.screens.includes(Services.State.screen)) {
                Services.State.view = "";
                Services.State.screen = null;
                Services.State.popupAnchor = -1;
            }
        }
    }
    Component.onCompleted: {
        Services.ThemeService.configure();
        Qt.callLater(shell.initializeTheme);
        Theme.index = Qt.binding(() => Services.State.theme);
        Theme.reducedMotion = Qt.binding(() => Services.State.reducedMotion);
    }
    function initializeTheme() {
        if (live || testing) Services.ThemeService.bootstrap();
    }
    Connections {
        target: Services.ThemeService
        function onInitialStateReadChanged() { Qt.callLater(shell.initializeTheme); }
    }
    Connections {
        target: Services.State
        function onWallpaperSettingsReadyChanged() { Qt.callLater(shell.initializeTheme); }
    }
    C.InterfaceFont {}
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
        function toggle(view: string): void {
            if (view === "power" && Services.State.view === "power" && Services.State.screen === shell.activeScreen)
                overlayLoader.item?.closeMenu?.();
            else if (shell.activeScreen)
                Services.State.toggle(view, shell.activeScreen);
        }
        function reload(): void { Quickshell.reload(false); }
        function status(): string { return "Fieldnote · " + (Theme.chromaPalette && !Services.ThemeService.active ? "Chroma" : Services.ThemeService.name) + " · " + (Services.State.view || "idle"); }
    }
    Variants {
        model: shell.live || shell.testing ? Quickshell.screens : []
        Wallpaper {}
    }
    Variants {
        model: Services.State.panel && (shell.live || shell.testing) ? Quickshell.screens : []
        Bar {
            unreadNotifications: notificationService.item?.unreadCount ?? 0
            onDismissPowerMenu: if (Services.State.view === "power") overlayLoader.item?.closeMenu?.()
        }
    }
    Loader {
        id: notificationService
        active: shell.live || shell.testing
        sourceComponent: NotificationBus {}
    }
    Loader {
        active: shell.activeScreen !== null && !Services.System.fullscreenOn(shell.activeScreen)
            && notificationService.item
            && notificationService.item.toasts.length > 0 && Services.State.view === ""
        sourceComponent: Toasts { bus: notificationService.item; screen: shell.activeScreen }
    }
    Loader {
        active: shell.activeScreen !== null && (shell.live || shell.testing) && Services.System.osd !== ""
        sourceComponent: Osd { screen: shell.activeScreen }
    }
    Loader {
        id: overlayLoader
        active: Services.State.view !== "" && shell.overlayScreen !== null && !shell.panelPopupBlocked
            && (Services.State.view !== "notifications" || notificationService.item !== null)
        sourceComponent: ({
            launcher: launcher, notifications: archive,
            power: power, calendar: calendar, battery: battery, wallpaper: picker,
            wifi: wifi, bluetooth: bluetooth, ethernet: ethernet, audio: audio, brightness: brightness, "lock-preview": lockPreview, appearance: appearance
        })[Services.State.view] ?? null
    }
    Component { id: calendar; CalendarPopup { screen: shell.overlayScreen } }
    Component { id: launcher; Launcher { screen: shell.overlayScreen } }
    Component { id: power; PowerMenu { screen: shell.overlayScreen } }
    Component { id: battery; BatteryMenu { screen: shell.overlayScreen } }
    Component { id: picker; WallpaperPicker { screen: shell.overlayScreen } }
    Component { id: wifi; WifiMenu { screen: shell.overlayScreen } }
    Component { id: bluetooth; BluetoothMenu { screen: shell.overlayScreen } }
    Component { id: ethernet; EthernetMenu { screen: shell.overlayScreen } }
    Component { id: audio; AudioMenu { screen: shell.overlayScreen } }
    Component { id: brightness; BrightnessMenu { screen: shell.overlayScreen } }
    Component { id: lockPreview; LockPreview { screen: shell.overlayScreen } }
    Component { id: appearance; Appearance { screen: shell.overlayScreen } }
    Connections {
        target: Services.ThemeService
        function onReported(message) {
            if (shell.live) Quickshell.execDetached(["notify-send", "Fieldnote Appearance", message]);
        }
    }
    Component { id: archive; Archive { bus: notificationService.item; screen: shell.overlayScreen } }
}
