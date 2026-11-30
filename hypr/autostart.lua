local function focus_external()
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.name == "HDMI-A-2" then
            hl.dispatch(hl.dsp.focus({monitor = monitor.name}))
            return
        end
    end
end

hl.on("hyprland.start", function()
    focus_external()
    hl.exec_cmd('"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/fieldnote-project/scripts/session-tools"')
end)
hl.on("monitor.added", function(monitor)
    if monitor.name == "HDMI-A-2" then focus_external() end
end)
