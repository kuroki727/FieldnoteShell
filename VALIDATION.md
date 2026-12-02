# Validation

Run `./validate.sh` as a regular user on the tested Arch environment. It checks Bash and Lua syntax, binding consistency, QML parsing, Qt Quick tests, fixture-based audio routing and theme commits, and isolated installation and rollback. `./validate.sh --portable` runs the same non-QML checks and is used by GitHub Actions.

For live checks, use `./validate.sh --live` in a Hyprland test session. It verifies the configured Lua profile, reloads or launches Fieldnote, then checks IPC, layer mapping and new QML diagnostics. Schedule live testing in a session where opening menus is expected.

The Chroma 0.3.0 integration was tested on Hyprland 0.57.2, Quickshell 0.3.2 and Qt 6.12.1. The session checks exercised all four Appearance modes, wallpaper selection and preview, intermediate frames in color transitions, both Hyprland border colors and the effective 21 themed Kitty colors. Hyprlock color substitution was checked using a fixture; authenticated locking and physical hardware transitions require manual testing.
