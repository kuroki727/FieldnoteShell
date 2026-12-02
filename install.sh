#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
source "$root/scripts/layout.sh"
mode=${1:-}
case "$mode" in ""|--packages|--stage) ;; *) printf 'Usage: %s [--packages|--stage]\n' "$0" >&2; exit 2 ;; esac
(( EUID != 0 )) || { printf 'Run as the desktop user.\n' >&2; exit 1; }
mapfile -t packages < <(tr -s '[:space:]' '\n' < "$root/scripts/packages")
if [[ $mode == --packages ]]; then
    sudo pacman -Syu --needed "${packages[@]}"
fi
if [[ $mode != --stage ]] && ! pacman -Q "${packages[@]}" >/dev/null; then
    printf 'Install package dependencies with ./install.sh --packages.\n' >&2
    exit 1
fi
lock_install
chroma_bin=${FIELDNOTE_CHROMA:-$(command -v chroma || true)}
chroma_bin=${chroma_bin:-${XDG_BIN_HOME:-$HOME/.local/bin}/chroma}
if "$chroma_bin" desktop render --help >/dev/null 2>&1; then
    printf "Chroma desktop palette interface available.\n"
else
    printf "Chroma desktop palette interface unavailable. Fieldnote will use its fallback palette. See README.md.\n" >&2
fi
mkdir -p -m 700 -- "$state/theme"
backup="$state/original"
managed="$state/managed"
for directory in "$config/hypr" "$config/fieldnote" "$config/xdg-desktop-portal" "$managed" "$backup" "$backup/files"; do
    if [[ -L $directory ]]; then printf 'Refusing linked configuration directory %s\n' "$directory" >&2; exit 1; fi
done
for rel in "${layouts[@]}"; do
    dest="$config/$rel"
    if [[ -d $dest && ! -L $dest ]]; then
        printf 'Refusing to replace directory %s\n' "$dest" >&2
        exit 1
    fi
done
mkdir -p -- "$config"/{hypr,fieldnote,xdg-desktop-portal} "$managed" "$backup/files"
# Snapshot every path that is about to be managed before replacing any of them.
if [[ ! -f $backup/ready ]]; then
    for rel in "${layouts[@]}"; do
        if present "$config/$rel"; then
            printf 'Backing up %s before replacing it with a Fieldnote link.\n' "$config/$rel" >&2
            mkdir -p -- "$backup/files/${rel%/*}"
            cp -aT -- "$config/$rel" "$backup/files/$rel"
        fi
    done
    touch "$backup/ready"
else
    for i in "${!layouts[@]}"; do
        dest="$config/${layouts[i]}"
        if present "$dest" && ! owned "$dest" "${sources[i]}"; then
            printf 'Configuration changed outside Fieldnote: %s\n' "$dest" >&2
            exit 1
        fi
    done
fi
temp=$(mktemp -d "$config/.fieldnote-install.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
cat > "$temp/hyprland.lua" <<'LUA'
local config = os.getenv("XDG_CONFIG_HOME")
if not config or config == "" then config = os.getenv("HOME") .. "/.config" end
require(config .. "/hypr/fieldnote-project/hypr/hyprland.lua")
LUA
while IFS= read -r line; do
    if [[ $line == '    path =' && -r $root/assets/local/lock.jpg ]]; then
        printf '    path = %s/hypr/fieldnote-project/assets/local/lock.jpg\n' "$config"
    else
        printf '%s\n' "$line"
    fi
done < "$root/hypr/hyprlock.conf" > "$temp/hyprlock.conf"
mv -fT -- "$temp/hyprland.lua" "$managed/hyprland.lua"
mv -fT -- "$temp/hyprlock.conf" "$managed/hyprlock.conf"
for i in "${!layouts[@]}"; do
    dest="$config/${layouts[i]}"
    owned "$dest" "${sources[i]}" && continue
    ln -s -- "${sources[i]}" "$temp/link"
    mv -fT -- "$temp/link" "$dest"
done
printf 'Fieldnote configuration linked. Snapshot: %s\n' "$backup"
if [[ $mode == --stage ]]; then printf 'Configuration staged; package installation was skipped.\n'; fi
