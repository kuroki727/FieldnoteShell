#!/usr/bin/env bash
set -euo pipefail
seconds=${1:-15}
[[ $seconds =~ ^[1-9][0-9]?$ ]] || { echo 'Enter a duration between 1 and 99 seconds' >&2; exit 2; }
measure() {
    local pid=$1 label=$2
    local rss pss cpu before after
    read -r rss pss < <(awk '/^Rss:/ {r=$2} /^Pss:/ {p=$2} END {print r,p}' "/proc/$pid/smaps_rollup")
    before=$(awk '{print $14+$15}' "/proc/$pid/stat")
    sleep "$seconds"
    after=$(awk '{print $14+$15}' "/proc/$pid/stat")
    cpu=$(awk -v ticks="$((after-before))" -v hz="$(getconf CLK_TCK)" -v seconds="$seconds" 'BEGIN {printf "%.2f%%", 100*ticks/hz/seconds}')
    printf '%-12s pid=%s RSS=%s KiB PSS=%s KiB CPU=%s over %ss\n' "$label" "$pid" "$rss" "$pss" "$cpu" "$seconds"
}
if (( $# == 3 )); then
    measure "$2" Hyprland & hypr_measure=$!
    measure "$3" Quickshell & shell_measure=$!
    status=0
    wait "$hypr_measure" || status=1
    wait "$shell_measure" || status=1
    exit "$status"
fi
printf 'Usage: %s SECONDS HYPRLAND_PID QUICKSHELL_PID\n' "$0" >&2
exit 2
