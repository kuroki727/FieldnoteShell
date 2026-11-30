#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export XDG_CONFIG_HOME="$fixture/config" XDG_STATE_HOME="$fixture/state"
unset HYPRLAND_INSTANCE_SIGNATURE
mkdir -p "$XDG_CONFIG_HOME/hypr"
old="$XDG_CONFIG_HOME/hypr/hyprland.lua"
printf 'previous configuration\n' > "$old"
"$root/install.sh" --stage >/dev/null
test -L "$old"
test -L "$XDG_CONFIG_HOME/hypr/fieldnote-project"
"$root/install.sh" --stage >/dev/null
"$root/rollback.sh" >/dev/null
test ! -L "$old"
diff -u <(printf 'previous configuration\n') "$old"
test ! -e "$XDG_CONFIG_HOME/hypr/hypridle.conf"
"$root/rollback.sh" >/dev/null
printf 'Installation, repeat installation, rollback and repeat rollback passed in temporary XDG directories.\n'
