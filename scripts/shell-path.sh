# Sourced by the session owner, IPC launcher and live checks.
shell_config="$root/shell.qml"
installed_shell="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/fieldnote-project/shell.qml"
if [[ $installed_shell -ef $shell_config ]]; then
    shell_config=$installed_shell
fi

# Quickshell 0.3.2 gives the installed symlink and real path separate IDs.
find_shell() {
    qs list -a -j | jq -er --arg installed "$shell_config" --arg real "$root/shell.qml" '
        if type == "array" then
            (map(select(.config_path == $installed)) + map(select(.config_path == $real)))
            | first // empty
        else empty end' 2>/dev/null
}
