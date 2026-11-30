local config = os.getenv("XDG_CONFIG_HOME")
if not config or config == "" then config = os.getenv("HOME") .. "/.config" end
local modules = config .. "/hypr/fieldnote-project/hypr/"
for _, name in ipairs({
    "environment", "monitors", "input", "appearance", "animations", "rules", "bindings", "autostart"
}) do
    require(modules .. name .. ".lua")
end
