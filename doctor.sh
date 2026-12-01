#!/usr/bin/env bash
set -uo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
source "$root/scripts/layout.sh"
missing=0
while read -r line; do
    read -ra packages <<< "$line"
    for package in "${packages[@]}"; do
        pacman -Q "$package" 2>/dev/null || { printf 'Missing package: %s\n' "$package"; missing=1; }
    done
done < "$root/scripts/packages"
printf '\nSession and Qt packages:\n'
for package in ly qt6-base qt6-wayland; do
    pacman -Q "$package" 2>/dev/null || true
done
printf 'Fieldnote session log: %s/session.log\n' "$state"
printf '\nDisplay manager unit: '
systemctl show display-manager.service -p Id -p ActiveState 2>/dev/null || printf 'unavailable\n'
printf '\nWayland sessions:\n'
find /usr/share/wayland-sessions -maxdepth 1 -name '*.desktop' -printf '%f\n' | sort
printf '\nConnected DRM outputs:\n'
for file in /sys/class/drm/card*-*/status; do
    [[ -r $file ]] && [[ $(<"$file") == connected ]] && printf '%s\n' "${file%/status}"
done
printf '\nConfiguration snapshot: %s/original\n' "$state"
for i in "${!layouts[@]}"; do
    owned "$config/${layouts[i]}" "${sources[i]}" || printf 'Link absent: %s\n' "${layouts[i]}"
done
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl monitors
    qs ipc -p "$root/shell.qml" call fieldnote status
fi
exit "$missing"
