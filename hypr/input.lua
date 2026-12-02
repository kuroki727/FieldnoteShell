hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        sensitivity = 0,
        resolve_binds_by_sym = false,
        touchpad = {natural_scroll = true, tap_to_click = true, disable_while_typing = true},
    },
})

-- Refresh the Hyprlock label after the compositor processes the Caps Lock event.
-- XKB keycode 66 is Caps Lock. Observing the event leaves its key behavior intact.
hl.on("input.keyboard.key", function(keycode, _, state)
    if keycode ~= 66 or (state ~= 1 and state ~= 0) then return end
    hl.exec_cmd([[pkill --signal USR2 --require-handler --exact --euid "$(id -u)" --env "HYPRLAND_INSTANCE_SIGNATURE=$HYPRLAND_INSTANCE_SIGNATURE" hyprlock]])
end)
