# Architecture

## Session and IPC

The Lua profile in `hypr/` loads the monitor, input, window, appearance, binding and autostart modules. On session startup, `scripts/session-tools` acquires a per-session lock and starts Quickshell and the session helpers. It restarts Quickshell after abnormal exits with backoff and records output in the Fieldnote state directory.

`shell.qml` is the Quickshell entry point. Its `fieldnote` IPC target exposes popup toggling, status and hot reload. `scripts/fieldnote` resolves the active config using `scripts/shell-path.sh`; an installed symlink and the physical checkout can have different Quickshell instance IDs. Hyprland bindings call this helper.

One background and panel are managed for each output. A loader creates the current popup when requested and releases it after closing. `components/` holds shared controls and `ManagedPopup` handles popup positioning, lifetime and focus. `themes/Theme.qml` supplies colors, typography, geometry and animation defaults.

## System menus and state

`services/State.qml` owns persistent shell settings and current view state. It loads and watches `fieldnote/settings.json` under XDG Config. `services/System.qml` collects state from PipeWire, UPower, NetworkManager, BlueZ, Hyprland and the backlight interface. Menus in `modules/devices/` and `modules/battery/` consume those models; helper scripts perform explicit routing or threshold changes. Notifications have their own bus and in-memory archive. The launcher indexes desktop entries and evaluates calculator input with a separate parser.

## Wallpaper and palette flow

`WallpaperPicker.qml` lists and filters local images. `WallpaperTransition.qml` prepares the selected image on the relevant output surfaces and coordinates the wallpaper transition. In automatic Dynamic and Hybrid modes it requests a palette from ThemeService before committing the new wallpaper and color state. Preview requests show palette swatches without committing settings.

`Appearance.qml` keeps a working copy of settings and sends it to `services/ThemeService.qml` on Apply. ThemeService manages one bridge process, tracks pending wallpaper render requests and watches the saved palette documents. It validates palette shape before publishing an accepted document as a unit. Readers can use the active document, a previous valid document or the embedded theme fallback.

`scripts/chroma-theme` is the Python bridge to the standalone `chroma desktop` CLI. Chroma owns color math, image sampling, semantic roles and ANSI generation. The bridge validates the returned document, serializes state writes using a file lock, and atomically replaces JSON documents. `Theme.qml` interpolates from the currently displayed colors to the new semantic roles using a shared blend value.

## External adapters and rollback

The bridge updates optional adapters after committing the palette. Hyprland receives validated RGB colors through Lua IPC and also reads its generated color file on profile load. Kitty uses a generated override after the base profile on the next Fieldnote launch. Hyprlock can receive a generated color overlay in its temporary launch config. GTK and Fuzzel fragments are manual imports. Adapter failures are returned as warnings to Appearance and the CLI.

Telegram Desktop receives a local `chroma.tdesktop-theme` through the bridge.
Chroma journals theme-file updates independently. The enable switch is local
to the machine and survives appearance rollback. The first activation and
selection of a different Telegram theme happen in the client.

Theme rollback commits the previous accepted document through the bridge and reapplies its adapter settings. The wallpaper remains a shell setting. Installation rollback is separate: `rollback.sh` checks ownership of the managed links, restores the original XDG entries and retains the snapshot.

`lock.qml` is a separate experimental Quickshell locker with Wayland session-lock and PAM. The launcher defaults to Hyprlock and uses a shared mutex across both backends. `lock-preview` opens a visual preview from the regular shell.
