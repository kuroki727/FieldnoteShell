import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../../services" as Services

Scope {
    id: bus
    property bool available: Quickshell.env("FIELDNOTE_NOTIFICATIONS") !== "0"
    property var history: []
    readonly property bool viewingHistory: Services.State.view === "notifications"
    readonly property int unreadCount: history.filter(entry => entry.unread).length
    onViewingHistoryChanged: if (viewingHistory) {
        for (const entry of history) entry.unread = false;
        history = [...history];
    }
    property var pending: []
    property var toasts: []

    function receive(notification) {
        notification.tracked = true;
        const timeout = notification.expireTimeout;
        const urgent = notification.urgency === NotificationUrgency.Critical;
        const lifetime = timeout < 0 ? (urgent ? 0 : 6000) : timeout * 1000;
        const entry = {
            id: notification.id,
            application: notification.appName || "Application",
            icon: notification.appIcon,
            receivedAt: new Date(),
            summary: notification.summary,
            body: notification.body,
            ref: notification,
            urgent,
            unread: !viewingHistory && !notification.lastGeneration,
            expires: lifetime > 0 ? Date.now() + lifetime : 0,
            toastUntil: Date.now() + (lifetime > 0 ? Math.min(lifetime, 12000) : 9000)
        };
        pending = [entry, ...pending.filter(old => old.id !== entry.id)];
        if (!notification.transient) {
            history = [entry, ...history.filter(old => old.id !== entry.id)].slice(0, 100);
        }
        if ((!Services.State.dnd || urgent) && !notification.lastGeneration)
            toasts = [entry, ...toasts.filter(old => old.id !== entry.id)].slice(0, 3);
        notification.closed.connect(() => {
            entry.ref = null;
            pending = pending.filter(old => old !== entry);
            toasts = toasts.filter(old => old !== entry);
            history = [...history];
            reschedule();
        });
        reschedule();
    }
    function reschedule() {
        timeoutTimer.stop();
        const deadlines = pending.filter(item => item.expires > 0).map(item => item.expires)
            .concat(toasts.map(item => item.toastUntil));
        if (deadlines.length) {
            timeoutTimer.interval = Math.min(2147483647, Math.max(1, Math.min(...deadlines) - Date.now()));
            timeoutTimer.start();
        }
    }
    function dismiss(entry) {
        if (entry.ref) entry.ref.dismiss();
        history = history.filter(item => item !== entry);
    }
    function clear() {
        const entries = [...pending];
        history = [];
        for (const entry of entries) if (entry.ref) entry.ref.dismiss();
    }

    Loader {
        active: bus.available
        sourceComponent: NotificationServer {
            actionsSupported: true
            bodySupported: true
            keepOnReload: true
            onNotification: notification => bus.receive(notification)
        }
    }
    Connections {
        target: Services.State
        function onDndChanged() {
            if (Services.State.dnd) bus.toasts = bus.toasts.filter(item => item.urgent);
        }
    }
    Timer {
        id: timeoutTimer
        onTriggered: {
            const now = Date.now();
            for (const entry of [...bus.pending]) {
                if (entry.ref && entry.expires && entry.expires <= now) entry.ref.expire();
            }
            bus.toasts = bus.toasts.filter(entry => entry.toastUntil > now);
            bus.reschedule();
        }
    }
}
