//@ pragma IconTheme Adwaita
//@ pragma DefaultEnv QT_QUICK_CONTROLS_STYLE = Basic
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "components" as C
import "modules/lock"
import "services" as Services
import "themes"

ShellRoot {
    id: locker
    readonly property bool armed: Quickshell.env("FIELDNOTE_LOCK_ARMED") === "1"
    property string password: ""
    property bool answered: false
    property string warning: ""
    property bool rejected: false
    property bool authenticated: false
    property bool attemptPending: false

    C.InterfaceFont {}
    LockStatus { id: readings }

    Component.onCompleted: {
        Services.ThemeService.configure(true);
        Quickshell.watchFiles = false;
        Theme.index = Qt.binding(() => Services.State.theme);
        Theme.reducedMotion = Qt.binding(() => Services.State.reducedMotion);
        if (armed) {
            // Wait for the QML generation to activate before requesting the lock.
            // Reading locked immediately during construction can return false
            // even though Quickshell will submit the request on activation.
            Qt.callLater(() => { session.locked = true; });
        } else {
            Qt.callLater(Qt.quit);
        }
    }

    function authenticate(secret) {
        if (!session.locked || !session.secure || attemptPending || auth.active || authenticated || !secret.length) return;
        attemptPending = true;
        password = secret;
        answered = false;
        rejected = false;
        warning = "";
        console.info("Fieldnote lock: starting PAM attempt");
        if (!auth.start()) {
            attemptPending = false;
            console.warn("Fieldnote lock: PAM did not start");
            password = "";
            warning = qsTr("Authentication could not start.");
        }
    }

    PamContext {
        id: auth
        configDirectory: "/etc/pam.d"
        config: "hyprlock"
        onPamMessage: {
            if (!responseRequired) return;
            if (!locker.attemptPending || responseVisible || locker.answered || !locker.password.length) {
                locker.password = "";
                locker.warning = qsTr("Unsupported authentication prompt.");
                console.warn("Fieldnote lock: unsupported PAM conversation");
                abort();
                return;
            }

            const response = locker.password;
            locker.password = "";
            locker.answered = true;
            respond(response);
        }
        onCompleted: result => {
            const validAttempt = locker.attemptPending && locker.answered && !locker.warning;
            locker.password = "";
            locker.answered = false;
            console.info("Fieldnote lock: PAM completed", result);
            if (result === PamResult.Success && validAttempt && session.locked && session.secure) {
                locker.authenticated = true;
                console.info("Fieldnote lock: requesting Wayland unlock");
                session.locked = false;
            } else if (!locker.warning) {
                locker.rejected = result === PamResult.Failed;
                locker.warning = locker.rejected ? qsTr("Incorrect password.") : qsTr("Authentication failed.");
            }
            locker.attemptPending = false;
        }
        onError: error => {
            locker.password = "";
            locker.warning = qsTr("Authentication service unavailable.");
            console.warn("Fieldnote lock: PAM service error", error);
        }
    }

    // Only process cleanup is delayed. Keep the Qt Wayland event loop alive
    // after sending unlock_and_destroy; local property signals are not a server ACK.
    Timer { id: exitAfterUnlock; interval: 1000; onTriggered: Qt.quit() }

    WlSessionLock {
        id: session
        onSecureStateChanged: console.info("Fieldnote lock: secure", secure)
        onLockStateChanged: {
            console.info("Fieldnote lock: locked", locked, "authenticated", locker.authenticated);
            if (locked) return;
            if (locker.authenticated) {
                exitAfterUnlock.start();
            } else {
                locker.password = "";
                if (auth.active) auth.abort();
                console.warn("Fieldnote lock: compositor ended the lock before authentication");
                Qt.callLater(Qt.quit);
            }
        }

        WlSessionLockSurface {
            id: surface
            color: Theme.scrim
            LockView {
                anchors.fill: parent
                outputName: surface.screen?.name ?? ""
                status: readings
                secure: session.locked && session.secure && !locker.authenticated
                busy: locker.attemptPending || auth.active
                errorText: locker.warning
                rejected: locker.rejected
                onSubmitted: secret => locker.authenticate(secret)
                onRefreshKeyboard: readings.refresh(true)
            }
        }
    }
}
