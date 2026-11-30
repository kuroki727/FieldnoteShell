#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
source "$root/scripts/layout.sh"
[[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || { printf 'Run rollback outside the Hyprland session.\n' >&2; exit 1; }
lock_install
backup="$state/original"
[[ -f $backup/ready ]] || { printf 'No Fieldnote installation snapshot.\n'; exit 0; }
for i in "${!layouts[@]}"; do
    rel=${layouts[i]}
    dest="$config/$rel"
    saved="$backup/files/$rel"
    if present "$dest" && ! owned "$dest" "${sources[i]}"; then
        if ! present "$saved" || ! diff --no-dereference -qr -- "$dest" "$saved" >/dev/null; then
            printf 'Configuration changed outside Fieldnote: %s\n' "$dest" >&2
            exit 1
        fi
    fi
done
temp=$(mktemp -d "$config/.fieldnote-restore.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
for i in "${!layouts[@]}"; do
    rel=${layouts[i]}
    dest="$config/$rel"
    saved="$backup/files/$rel"
    if present "$saved"; then
        owned "$dest" "${sources[i]}" || ! present "$dest" || continue
        cp -aT -- "$saved" "$temp/restored"
        mv -fT -- "$temp/restored" "$dest"
    elif owned "$dest" "${sources[i]}"; then
        rm -- "$dest"
    fi
done
archive=$(mktemp -d "$state/rollback.XXXXXXXX")
mv -T -- "$backup" "$archive/original"
printf 'Restored user configuration. Snapshot retained at %s/original\n' "$archive"
