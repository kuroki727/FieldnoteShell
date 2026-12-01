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
    config_errors=$(hyprctl configerrors)
    if [[ -n $config_errors ]]; then
        printf '%s\n' "$config_errors" >&2
        exit 1
    fi
    tests/live.sh "$root"
fi
