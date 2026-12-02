local d = hl.dsp
local bind = hl.bind
local utility = '"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/fieldnote-project/scripts/fieldnote" '
local function command(key, args, flags)
    bind(key, d.exec_cmd(utility .. args), flags or {})
end
command("SUPER + Return", "terminal")
command("SUPER + D", "panel launcher")
command("SUPER + code:25", "panel wallpaper")
command("SUPER + E", "files")
command("SUPER + N", "panel notifications")
command("SUPER + L", "lock")
command("SUPER + SHIFT + S", "shot area")
command("SUPER + SHIFT + P", "shot screen")
command("SUPER + SHIFT + E", "panel power")
command("SUPER + SHIFT + R", "reload")
command("SUPER + SHIFT + Q", "logout")
bind("SUPER + Q", d.window.close())
-- Use the physical F key in both groups (evdev 33, XKB 41).
bind("SUPER + code:41", d.window.float({action = "toggle"}))
bind("SUPER + SHIFT + code:41", d.window.fullscreen({mode = "fullscreen", action = "toggle"}))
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
for key, offset in pairs({
    Left = {-24, 0}, Down = {0, 24}, Up = {0, -24}, Right = {24, 0},
}) do
    bind("SUPER + CTRL + " .. key, d.window.resize({x = offset[1], y = offset[2], relative = true}), {repeating = true})
end
bind("SUPER + CTRL + SHIFT + Left", d.window.move({monitor = "l"}))
bind("SUPER + CTRL + SHIFT + Right", d.window.move({monitor = "r"}))
command("XF86AudioRaiseVolume", "volume up", {repeating = true, locked = true})
command("XF86AudioLowerVolume", "volume down", {repeating = true, locked = true})
command("XF86AudioMute", "volume mute", {locked = true})
command("XF86AudioMicMute", "volume mic", {locked = true})
command("XF86MonBrightnessUp", "brightness up", {repeating = true, locked = true})
command("XF86MonBrightnessDown", "brightness down", {repeating = true, locked = true})
for key, action in pairs({XF86AudioPlay = "play-pause", XF86AudioNext = "next", XF86AudioPrev = "previous"}) do
    bind(key, d.exec_cmd("playerctl " .. action), {locked = true})
end
