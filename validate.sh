#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
cd -- "$root"
mode=${1:---static}
case "$mode" in --portable|--static|--live) ;; *) echo 'Usage: ./validate.sh [--portable|--static|--live]' >&2; exit 2 ;; esac
find . -path './.git' -prune -o \( -name '*.sh' -o -path './scripts/fieldnote' -o -path './scripts/session-tools' -o -path './scripts/battery-thresholds' -o -path './scripts/audio-routing' -o -path './scripts/lock-background' \) -type f -print0 |
    xargs -0 -n1 bash -n
find hypr -name '*.lua' -print0 | xargs -0 -n1 luac -p
lua tests/bindings.lua
tests/audio-routing.sh
python3 tests/chroma-theme.py
if [[ $mode != --portable ]]; then
    find components modules services tests themes -name '*.qml' -print0 |
        xargs -0 /usr/lib/qt6/bin/qmlformat --ignore-settings >/dev/null
    /usr/lib/qt6/bin/qmlformat --ignore-settings shell.qml lock.qml >/dev/null
    QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input tests
    bash tests/notifications.sh
    bash tests/lock-startup.sh
fi
tests/install.sh
git diff --check
git diff --cached --check
if [[ $mode == --live ]]; then
    cfg=${XDG_CONFIG_HOME:-$HOME/.config}
    Hyprland --verify-config --config "$cfg/hypr/hyprland.lua"
    if ! config_errors=$(hyprctl configerrors); then
        printf '%s\n' 'Cannot access Hyprland IPC for live validation.' >&2
        exit 1
    fi
    if [[ -n $config_errors ]]; then
        printf '%s\n' "$config_errors" >&2
        exit 1
    fi
    tests/live.sh "$root"
fi
