#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
cd -- "$root"
mode=${1:---static}
case "$mode" in --static|--live) ;; *) echo 'Usage: ./validate.sh [--static|--live]' >&2; exit 2 ;; esac
find . -path './.git' -prune -o \( -name '*.sh' -o -path './scripts/fieldnote' -o -path './scripts/session-tools' \) -type f -print0 |
    xargs -0 -n1 bash -n
find hypr -name '*.lua' -print0 | xargs -0 -n1 luac -p
lua tests/bindings.lua
find . -name '*.qml' -print0 | xargs -0 -n1 /usr/lib/qt6/bin/qmlformat --ignore-settings >/dev/null
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input tests
tests/install.sh
git diff --check
if [[ $mode == --live ]]; then
    cfg=${XDG_CONFIG_HOME:-$HOME/.config}
    Hyprland --verify-config --config "$cfg/hypr/hyprland.lua"
    hyprctl configerrors
    hyprctl -j monitors | jq -e 'length > 0'
    for view in launcher dashboard calendar notifications settings power; do
        qs ipc -p "$root/shell.qml" call fieldnote toggle "$view"
        qs ipc -p "$root/shell.qml" call fieldnote status | grep -F "$view"
    done
    qs ipc -p "$root/shell.qml" call fieldnote toggle power
    qs ipc -p "$root/shell.qml" call fieldnote reload
    qs ipc -p "$root/shell.qml" call fieldnote status
fi
