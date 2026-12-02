-- Keep app-requested maximize events from overriding the tiled layout.
-- Super+M and Super+F still use the compositor's explicit window actions.
hl.window_rule({
    name = "fieldnote-ignore-app-maximize",
    match = {class = ".*"},
    suppress_event = "maximize",
})

hl.window_rule({match = {class = "^(org[.]pulseaudio[.]pavucontrol|pavucontrol)$"}, float = true})
