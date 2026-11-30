local bindings = {}
local function dispatcher()
    return function() end
end
local dispatchers = setmetatable({}, {__index = dispatcher})
setmetatable(dispatchers, {__index = function(_, key)
    if key == "window" then return setmetatable({}, {__index = dispatcher}) end
    return dispatcher()
end})
hl = {
    dsp = dispatchers,
    bind = function(key, _, flags)
        local canonical = key:gsub("%s", ""):upper()
        assert(not bindings[canonical], "duplicate bind " .. key)
        bindings[canonical] = {flags = flags}
    end,
}
dofile("hypr/bindings.lua")
assert(bindings["SUPER+SHIFT+S"] and bindings["SUPER+SHIFT+P"] and bindings["SUPER+L"])
for i = 1, 9 do
    assert(bindings["SUPER+" .. i] and bindings["SUPER+SHIFT+" .. i])
end
print("Lua binding keys are unique")
