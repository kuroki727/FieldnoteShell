#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} != --private-bus ]]; then
    fixture=$(mktemp -d)
    trap 'rm -rf -- "$fixture"' EXIT
    mkdir -m 700 "$fixture/runtime"
    XDG_RUNTIME_DIR="$fixture/runtime" dbus-run-session -- bash "$0" --private-bus "$fixture"
    exit
fi

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
fixture=$2
pid=
cleanup() {
    local status=$?
    if [[ -n $pid ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    if ((status != 0)); then cat "$fixture/quickshell.log" >&2; fi
}
trap cleanup EXIT
mkdir -p "$fixture/modules" "$fixture/scripts"
cp -R "$root/modules/notifications" "$fixture/modules/"
cp -R "$root/components" "$root/services" "$root/themes" "$fixture/"
cp "$root/tests/notifications.qml" "$fixture/shell.qml"
# Isolate completion signaling from Chroma and the user's integrations.
cat >"$fixture/scripts/chroma-theme" <<'BRIDGE'
#!/usr/bin/env bash
[[ $1 == apply ]] || exit 1
printf '%s\n' '{}'
BRIDGE
chmod +x "$fixture/scripts/chroma-theme"

unset WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE
export XDG_RUNTIME_DIR="$fixture/runtime" XDG_CONFIG_HOME="$fixture/config" XDG_STATE_HOME="$fixture/state"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
qs --no-color -p "$fixture/shell.qml" >"$fixture/quickshell.log" 2>&1 &
pid=$!
ipc() { timeout 2 qs ipc -p "$fixture/shell.qml" call test "$@"; }
await_snapshot() {
    local snapshot=
    for ((attempt = 0; attempt < 50; attempt++)); do
        if snapshot=$(ipc snapshot 2>/dev/null) && jq -e "$1" <<<"$snapshot" >/dev/null 2>&1; then return; fi
        sleep .05
    done
    printf 'Expected %s\nReceived %s\n' "$1" "$snapshot" >&2
    return 1
}
await_snapshot '.history == []'
timeout 4 gdbus wait --session org.freedesktop.Notifications

expired=$(notify-send -p -t 200 'Expiring')
await_snapshot '.pending == [] and .toasts == [] and .unread == 1 and .history[0].summary == "Expiring"'
ipc dismiss "$expired"
await_snapshot '.history == [] and .unread == 0'

active=$(notify-send -p -t 0 'Original' 'Old body')
[[ $(notify-send -r "$active" -p -t 0 'Updated' 'New body') == "$active" ]]
await_snapshot ".pending == [$active] and .toasts == [$active] and .unread == 1
    and .history == [{id: $active, summary: \"Updated\", body: \"New body\"}]"
[[ $(notify-send -r "$active" -p -t 0 -h boolean:transient:true 'Transient') == "$active" ]]
await_snapshot ".pending == [$active] and .toasts == [$active] and .history == []"
ipc dismiss "$active"
ipc dismiss "$active"
await_snapshot '.pending == [] and .toasts == [] and .history == []'

fresh=$(notify-send -r "$active" -p -t 0 'New notification')
[[ $fresh != "$active" ]]
ipc dismiss "$fresh"
await_snapshot '.history == [] and .pending == []'

notify-send -t 0 'Archived'
notify-send -t 0 -h boolean:transient:true 'Skip archive'
await_snapshot '(.pending | length) == 2 and .unread == 1 and (.history | length) == 1'
ipc readArchive
await_snapshot '.unread == 0'
ipc clear
ipc clear
await_snapshot '.pending == [] and .toasts == [] and .history == []'

ipc dnd
silent=$(notify-send -p -t 0 'Silent')
urgent=$(notify-send -p -t 0 -u critical 'Critical')
await_snapshot ".toasts == [$urgent] and .pending == [$urgent, $silent]"
ipc dismiss "$urgent"
await_snapshot ".pending == [$silent] and .toasts == [] and .unread == 0 and (.history | length) == 1"
ipc clear
await_snapshot '.history == [] and .pending == []'
ipc applyTheme
await_snapshot '.operation == "apply:true"'
[[ $(ipc lockPalette) == '#aabbcc' ]]
if grep -E 'ERROR|WARN' "$fixture/quickshell.log"; then exit 1; fi
printf '%s\n' 'D-Bus notification, theme completion and native lock palette regressions passed.'
