import QtQuick
import Quickshell
import Quickshell.Io
import "modules/notifications"
import "services" as Services
import "themes"

ShellRoot {
    id: fixture
    property string completedOperation: ""

    Connections {
        target: Services.ThemeService
        function onOperationFinished(action, ok) {
            fixture.completedOperation = action + ":" + ok;
        }
    }

    NotificationBus { id: bus; available: true }

    IpcHandler {
        target: "test"
        function snapshot(): string {
            return JSON.stringify({
                history: bus.history.map(entry => ({id: entry.id, summary: entry.summary, body: entry.body})),
                unread: bus.unreadCount,
                operation: fixture.completedOperation,
                pending: bus.pending.map(entry => entry.id),
                toasts: bus.toasts.map(entry => entry.id)
            });
        }
        function dismiss(id: string): void { bus.dismiss(Number(id)); }
        function clear(): void { bus.clear(); }
        function readArchive(): void { Services.State.view = "notifications"; }
        function dnd(): void { Services.State.dnd = true; }
        function applyTheme(): void {
            Services.ThemeService.apply(Services.ThemeService.settings);
        }
        function lockPalette(): string {
            Services.ThemeService.current = {
                settings: {animate: true, duration: 350, lock: false},
                palette: {colors: Object.assign({}, Theme.mapped(), {lockForeground: "#aabbcc"})}
            };
            Services.ThemeService.configure(true);
            return String(Theme.lockForeground);
        }
    }
}
