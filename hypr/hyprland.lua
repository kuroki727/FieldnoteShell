for _, name in ipairs({
    "environment", "monitors", "input", "appearance", "animations", "rules", "bindings", "autostart"
}) do
    require(name)
end
