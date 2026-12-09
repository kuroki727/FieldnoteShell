#!/usr/bin/env bash
set -euo pipefail
root=$1
source "$root/scripts/shell-path.sh"
config=$shell_config
if instance=$(find_shell); then config=$(jq -er .config_path <<<"$instance"); fi
ipc() { timeout 3 qs ipc -p "$config" call fieldnote "$@"; }
logs() { qs log --no-color --log-times -p "$config"; }
new_logs() {
    logs | awk -v since="$baseline" 'substr($0, 1, 23) >= since'
}
await_view() {
    local view=$1
    for ((attempt = 0; attempt < 30; attempt++)); do
        if ipc status 2>/dev/null | grep -Eq " · $view$"; then return 0; fi
        sleep .15
    done
    printf 'Timed out waiting for the %s view\n' "$view" >&2
    return 1
}
ready() {
    local log
    for ((attempt = 0; attempt < 30; attempt++)); do
        if ipc status 2>/dev/null | grep -q '^Fieldnote · '; then
            log=$(new_logs 2>/dev/null) || log=
            if grep -Fq 'Configuration Loaded' <<<"$log"; then return; fi
        fi
        sleep .2
    done
    logs >&2
    return 1
}

monitors=$(hyprctl -j monitors | jq -ce 'map(.name) | select(length > 0)')
# Quickshell 0.3.2 prints a text diagnostic even with --json when empty.
instances=$(qs list -j -p "$config")
if [[ $instances == "No running instances"* ]]; then instances='[]'; fi
count=$(jq -er 'if type == "array" then length else error("Expected an instance list") end' <<<"$instances")
baseline=$(date "+%Y-%m-%d %H:%M:%S")
if ((count == 0)); then
    setsid --fork "$1/scripts/session-tools" </dev/null >/dev/null 2>&1
else
    ipc reload
fi
ready
instances=$(qs list -j -p "$config")
pid=$(jq -er 'select(length == 1) | .[0].pid' <<<"$instances")
hyprctl -j layers | jq -e --argjson monitors "$monitors" --argjson pid "$pid" '
    . as $layers | all($monitors[]; . as $name |
        all(["fieldnote-wallpaper", "fieldnote-bar"][]; . as $ns |
            [$layers[$name].levels[][] | select(.namespace == $ns and .pid == $pid and .w > 0 and .h > 0)]
            | length == 1))'
overlay_visible() {
    hyprctl -j layers | jq -e --argjson pid "$pid" '
        any(.[] | .levels[][]; .namespace == "fieldnote-panel" and .pid == $pid and .w > 0 and .h > 0)' >/dev/null
}
for view in launcher calendar notifications power battery wallpaper wifi bluetooth ethernet audio brightness lock-preview appearance audio audio audio; do
    ipc toggle "$view"
    await_view "$view"
    for ((attempt = 0; attempt < 20; attempt++)); do
        if overlay_visible; then break; fi
        sleep .05
    done
    ipc toggle "$view"
    await_view idle
    if ((attempt == 20)); then
        printf 'Hyprland did not map the %s overlay\n' "$view" >&2
        exit 1
    fi
done
log=$(new_logs)
if ! grep -Fq 'Configuration Loaded' <<<"$log" || grep -Eq 'ERROR|WARN scene:' <<<"$log"; then
    printf '%s\n' "$log" >&2
    exit 1
fi
printf 'Fieldnote live validation passed (PID %s)\n' "$pid"
