local internal = {output = "eDP-1", mode = "preferred", position = "auto-left", scale = 1}

hl.monitor({output = "", mode = "preferred", position = "auto", scale = 1})
hl.monitor({output = "HDMI-A-2", mode = "1920x1080@120", position = "0x0", scale = 1})
hl.monitor(internal)

local function lid_closed()
    local file = io.open("/proc/acpi/button/lid/LID/state", "r")
    if not file then return false end
    local state = file:read("*l")
    file:close()
    return state ~= nil and state:match("^state:%s+closed%s*$") ~= nil
end

local function external_active()
    for _, monitor in ipairs(hl.get_monitors()) do
        local name = monitor.name
        if monitor.enabled and not monitor.is_mirror
            and (name:match("^HDMI%-[AB]%-%d+$") or name:match("^DP%-%d+$")) then
            return true
        end
    end
    return false
end

local disabled = false
local pending = false
local function reconcile()
    if pending then return end
    pending = true
    -- Let Hyprland finish adding or removing the output before reading the layout.
    hl.timer(function()
        pending = false
        local should_disable = lid_closed() and external_active()
        if should_disable == disabled then return end

        -- Removing an output through its monitor rule lets Hyprland migrate its workspaces.
        hl.monitor(should_disable and {output = internal.output, disabled = true} or internal)
        disabled = should_disable
    end, {timeout = 1, type = "oneshot"})
end

hl.bind("switch:on:Lid Switch", reconcile, {locked = true, submap_universal = true})
hl.bind("switch:off:Lid Switch", reconcile, {locked = true, submap_universal = true})
hl.on("hyprland.start", reconcile)
hl.on("config.reloaded", function()
    -- The config verifier emits this event without starting the compositor timers.
    if #hl.get_monitors() > 0 then reconcile() end
end)
hl.on("monitor.added", reconcile)
hl.on("monitor.removed", reconcile)
hl.on("monitor.layout_changed", reconcile)
