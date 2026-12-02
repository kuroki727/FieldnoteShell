local window_style = {
    border_width = 3,
    active_border = "929b7c",
    inactive_border = "41433a",
    rounding = 6,
}

-- The bridge writes only validated RGB values. Load colors as data.
local data = os.getenv("XDG_DATA_HOME")
if not data or data:sub(1, 1) ~= "/" then data = os.getenv("HOME") .. "/.local/share" end
local generated = io.open(data .. "/fieldnote/generated/hyprland.colors", "r")
if generated then
    local active, inactive = generated:read("*l", "*l")
    generated:close()
    local function valid(color)
        return color and #color == 6 and color:match("^%x+$")
    end
    if valid(active) and valid(inactive) then
        window_style.active_border, window_style.inactive_border = active, inactive
    end
end

hl.config({
    general = {
        layout = "dwindle",
        gaps_in = 5,
        gaps_out = 8,
        border_size = window_style.border_width,
        ["col.active_border"] = "rgb(" .. window_style.active_border .. ")",
        ["col.inactive_border"] = "rgb(" .. window_style.inactive_border .. ")",
    },
    dwindle = {preserve_split = true},
    decoration = {rounding = window_style.rounding, blur = {enabled = false}, shadow = {enabled = false}},
})
