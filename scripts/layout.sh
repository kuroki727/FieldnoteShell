# Sourced by the installation tools.
config=${XDG_CONFIG_HOME:-$HOME/.config}
state=${XDG_STATE_HOME:-$HOME/.local/state}/fieldnote
[[ $config == /* && $state == /* && $config != *$'\n'* && $config != *'#'* ]] || {
    printf 'Use absolute XDG paths without newlines or # in XDG_CONFIG_HOME.\n' >&2
    exit 2
}
layouts=(hypr/fieldnote-project hypr/hyprland.lua hypr/hypridle.conf hypr/hyprlock.conf xdg-desktop-portal/hyprland-portals.conf)
sources=("$root" "$state/managed/hyprland.lua" "$root/hypr/hypridle.conf" "$state/managed/hyprlock.conf" "$root/hypr/hyprland-portals.conf")
lock_install() {
    umask 077
    mkdir -p -- "$state"
    exec 9>"$state/installation.lock"
    flock -x 9
}
present() { [[ -e $1 || -L $1 ]]; }
owned() { [[ -L $1 && $(readlink -- "$1") == "$2" ]]; }
