#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -m 700 "$fixture/runtime"
export XDG_RUNTIME_DIR="$fixture/runtime" XDG_CONFIG_HOME="$fixture/config"
export XDG_STATE_HOME="$fixture/state" XDG_DATA_HOME="$fixture/data"
export WAYLAND_DISPLAY=fieldnote-lock-test QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software
export FIELDNOTE_LOCK_ARMED=1 QS_DISABLE_CRASH_HANDLER=1
unset WAYLAND_SOCKET HYPRLAND_INSTANCE_SIGNATURE DISPLAY DBUS_SESSION_BUS_ADDRESS

protocol="$(pkg-config --variable=pkgdatadir wayland-protocols)/staging/ext-session-lock/ext-session-lock-v1.xml"
wayland-scanner server-header "$protocol" "$fixture/session-lock.h"
wayland-scanner private-code "$protocol" "$fixture/session-lock.c"
xdg="${protocol%%/staging/*}/stable/xdg-shell/xdg-shell.xml"
wayland-scanner server-header "$xdg" "$fixture/xdg-shell.h"
wayland-scanner private-code "$xdg" "$fixture/xdg-shell.c"
cc -I"$fixture" "$root/tests/lock-startup.c" "$fixture/session-lock.c" "$fixture/xdg-shell.c" \
    $(pkg-config --cflags --libs wayland-server) -o "$fixture/compositor"
"$fixture/compositor" &
compositor=$!
for ((attempt = 0; attempt < 50; attempt++)); do
    [[ -S $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY ]] && break
    sleep .02
done
ulimit -c 0
timeout 5 qs --no-color -p "${1:-$root/lock.qml}" >"$fixture/locker.log" 2>&1 &
locker=$!
result=0
wait "$compositor" || result=1
wait "$locker" || true
if ((result != 0)) || ! grep -Fq 'Fieldnote lock: secure true' "$fixture/locker.log"; then
    cat "$fixture/locker.log" >&2
    exit 1
fi
printf '%s\n' 'Locker survived delayed Wayland confirmation on a private socket.'
