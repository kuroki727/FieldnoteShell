hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")

local qt_platform_theme = os.getenv("QT_QPA_PLATFORMTHEME")
if not qt_platform_theme or qt_platform_theme == "" then
    hl.env("QT_QPA_PLATFORMTHEME", "xdgdesktopportal")
end
