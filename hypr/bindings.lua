local d = hl.dsp
local bind = hl.bind
local utility = '"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/fieldnote-project/scripts/fieldnote" '
local function command(key, args, flags)
    bind(key, d.exec_cmd(utility .. args), flags or {})
end
command("SUPER + Return", "terminal")
command("SUPER + D", "panel launcher")
command("SUPER + E", "files")
command("SUPER + N", "panel notifications")
command("SUPER + A", "panel dashboard")
command("SUPER + L", "lock")
command("SUPER + SHIFT + S", "shot area")
command("SUPER + SHIFT + P", "shot screen")
command("SUPER + SHIFT + E", "panel power")
command("SUPER + SHIFT + R", "reload")
command("SUPER + SHIFT + Q", "logout")
bind("SUPER + Q", d.window.close())
bind("SUPER + F", d.window.fullscreen({mode = "fullscreen", action = "toggle"}))
bind("SUPER + M", d.window.fullscreen({mode = "maximized", action = "toggle"}))
bind("SUPER + V", d.window.float({action = "toggle"}))
bind("SUPER + mouse:272", d.window.drag(), {mouse = true})
bind("SUPER + mouse:273", d.window.resize(), {mouse = true})
for n = 1, 9 do
    -- XKB keycodes for the physical number row (1–9).
    local key = "code:" .. (n + 9)
    bind("SUPER + " .. key, d.focus({workspace = n}))
    bind("SUPER + SHIFT + " .. key, d.window.move({workspace = n, follow = false}))
end
for key, direction in pairs({Left = "l", Down = "d", Up = "u", Right = "r", H = "l", J = "d", K = "u", L = "r"}) do
    if key ~= "L" then bind("SUPER + " .. key, d.focus({direction = direction})) end
    bind("SUPER + SHIFT + " .. key, d.window.move({direction = direction}))
end
command("XF86AudioRaiseVolume", "volume up", {repeating = true, locked = true})
command("XF86AudioLowerVolume", "volume down", {repeating = true, locked = true})
command("XF86AudioMute", "volume mute", {locked = true})
command("XF86AudioMicMute", "volume mic", {locked = true})
command("XF86MonBrightnessUp", "brightness up", {repeating = true, locked = true})
command("XF86MonBrightnessDown", "brightness down", {repeating = true, locked = true})
for key, action in pairs({XF86AudioPlay = "play-pause", XF86AudioNext = "next", XF86AudioPrev = "previous"}) do
    bind(key, d.exec_cmd("playerctl " .. action), {locked = true})
end
