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
        const entry = { id: notification.id, ref: notification };
        pending = [entry, ...pending];
        notificationSignals.createObject(bus, {target: notification, notificationId: entry.id});
        update(entry.id, notification.lastGeneration);
    }

    function update(id, carriedOver = false) {
        const entry = pending.find(item => item.id === id);
        if (!entry) return;
        const notification = entry.ref;
        // Quickshell exposes the raw D-Bus expiration timeout in milliseconds.
        const timeout = notification.expireTimeout;
        const urgent = notification.urgency === NotificationUrgency.Critical;
        const lifetime = timeout < 0 ? (urgent ? 0 : 6000) : timeout;
        const now = Date.now();
        Object.assign(entry, {
            application: notification.appName || "Application",
            icon: notification.appIcon,
            receivedAt: new Date(now),
            summary: notification.summary,
            body: notification.body,
            urgent,
            unread: !viewingHistory && !carriedOver,
            expires: lifetime > 0 ? now + lifetime : 0,
            toastUntil: now + (lifetime > 0 ? Math.min(lifetime, 12000) : 9000)
        });
        const archived = history.filter(old => old.id !== entry.id);
        history = notification.transient ? archived : [entry, ...archived].slice(0, 100);
        const visible = toasts.filter(old => old.id !== entry.id);
        toasts = (!Services.State.dnd || urgent) && !carriedOver
            ? [entry, ...visible].slice(0, 3) : visible;
        reschedule();
    }

    Component {
        id: notificationSignals
        Connections {
            id: watcher
            required property real notificationId
            // A replacement updates the same Notification object, without onNotification.
            // Refresh once after all its properties have been updated.
            function refresh() { if (target) bus.update(notificationId); }
            function onAppNameChanged() { Qt.callLater(refresh); }
            function onAppIconChanged() { Qt.callLater(refresh); }
            function onSummaryChanged() { Qt.callLater(refresh); }
            function onBodyChanged() { Qt.callLater(refresh); }
            function onUrgencyChanged() { Qt.callLater(refresh); }
            function onTransientChanged() { Qt.callLater(refresh); }
            function onExpireTimeoutChanged() { Qt.callLater(refresh); }
            function onActionsChanged() { Qt.callLater(refresh); }
            function onClosed() {
                target = null;
                bus.pending = bus.pending.filter(item => item.id !== notificationId);
                bus.toasts = bus.toasts.filter(item => item.id !== notificationId);
                bus.history = bus.history.map(item => item.id === notificationId
                    ? Object.assign({}, item, {ref: null}) : item);
                bus.reschedule();
                watcher.destroy();
            }
        }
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
    function dismiss(id) {
        const notification = pending.find(item => item.id === id)?.ref;
        history = history.filter(item => item.id !== id);
        pending = pending.filter(item => item.id !== id);
        toasts = toasts.filter(item => item.id !== id);
        notification?.dismiss();
        reschedule();
    }
    function clear() {
        const entries = pending;
        history = [];
        pending = [];
        toasts = [];
        for (const entry of entries) entry.ref?.dismiss();
        reschedule();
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
