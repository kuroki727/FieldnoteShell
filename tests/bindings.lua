local bindings = {}
local function dispatcher(_, name)
    return function(args) return {name = name, args = args} end
end
local dispatchers = setmetatable({
    window = setmetatable({}, {__index = dispatcher}),
}, {__index = dispatcher})
hl = {
    dsp = dispatchers,
    bind = function(key, action, flags)
        local canonical = key:gsub("%s", ""):upper()
        assert(not bindings[canonical], "duplicate bind " .. key)
        action.flags = flags or {}
        bindings[canonical] = action
    end,
}
dofile("hypr/bindings.lua")
assert(bindings["SUPER+SHIFT+S"] and bindings["SUPER+SHIFT+P"] and bindings["SUPER+L"])
assert(bindings["SUPER+SHIFT+Q"].args:match(" logout$"))
local floating = assert(bindings["SUPER+CODE:41"])
assert(floating.name == "float" and floating.args.action == "toggle")
assert(not floating.flags.repeating and not floating.flags.release)
local fullscreen = assert(bindings["SUPER+SHIFT+CODE:41"])
assert(fullscreen.name == "fullscreen" and fullscreen.args.mode == "fullscreen")
assert(not fullscreen.flags.repeating and not fullscreen.flags.release)
assert(not bindings["SUPER+F"] and not bindings["SUPER+SHIFT+F"])
assert(bindings["SUPER+CODE:25"].args:match(" panel wallpaper$") and not bindings["SUPER+W"])
for i = 1, 9 do
    local key = "CODE:" .. (i + 9)
    local focus = assert(bindings["SUPER+" .. key])
    local move = assert(bindings["SUPER+SHIFT+" .. key])
    assert(focus.name == "focus" and focus.args.workspace == i)
    assert(move.name == "move" and move.args.workspace == i and move.args.follow == false)
end
print("Lua bindings are unique and target all nine workspaces")
