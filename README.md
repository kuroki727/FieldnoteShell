# Fieldnote Shell

*A warm, minimal desktop shell for Hyprland, powered by Quickshell and Chroma.*

![Fieldnote Shell and Kitty above a misty Oregon forest](assets/screenshots/desktop.png)

Stable release packages are available from [GitHub Releases](https://github.com/kuroki727/FieldnoteShell/releases). See the [installation and upgrade guide](INSTALL.md) and [changelog](CHANGELOG.md).

## Introduction

Fieldnote brings a slim panel, focused desktop menus and wallpaper-driven color to Hyprland. Its Pacific Northwest palette pairs charcoal, moss and warm paper tones with quiet transitions and room for the wallpaper to show through.

## Dynamic Theming

*Change your wallpaper. Let Chroma handle the colors.*

Fieldnote uses its companion color engine, Chroma, to extract a semantic palette from each wallpaper. The panel, workspace indicators, menus and text ease into the new colors together. The optional Hyprland adapter updates the window borders.

![Dynamic wallpaper-driven theming](assets/showcase/dynamic-theme.gif)

[Full-resolution MP4](assets/showcase/dynamic-theme.mp4) · [Wallpaper credits and capture notes](docs/ASSETS.md#showcase-wallpapers)

| Foggy Forest | Roadside Night |
| --- | --- |
| [![Foggy Forest with moss-green accents](assets/screenshots/themes/foggy-forest.png)](assets/screenshots/themes/foggy-forest.png) | [![Roadside Night with warm gold accents](assets/screenshots/themes/roadside-night.png)](assets/screenshots/themes/roadside-night.png) |
| **Stillwater** | **Autumn Journal** |
| [![Stillwater with cool blue accents](assets/screenshots/themes/stillwater.png)](assets/screenshots/themes/stillwater.png) | [![Autumn Journal with russet accents](assets/screenshots/themes/autumn-journal.png)](assets/screenshots/themes/autumn-journal.png) |

## Screenshots

| Launcher | Wallpaper Picker |
| --- | --- |
| [![Launcher search](assets/screenshots/launcher.png)](assets/screenshots/launcher.png) | [![Wallpaper Picker and generated swatches](assets/screenshots/wallpaper-picker-preview.png)](assets/screenshots/wallpaper-picker-preview.png) |

<details>
<summary>Appearance modes and desktop menus</summary>

| Dynamic | Preset |
| --- | --- |
| ![Dynamic mode](assets/screenshots/appearance-dynamic.png) | ![Preset mode with Old Paper](assets/screenshots/appearance-preset.png) |
| **Hybrid** | **Custom** |
| ![Hybrid mode](assets/screenshots/appearance-hybrid.png) | ![Custom mode](assets/screenshots/appearance-custom.png) |
| **Calendar** | **Audio Mixer** |
| ![Calendar menu](assets/screenshots/calendar.png) | ![Audio Mixer](assets/screenshots/audio.png) |
| **Battery Menu** | **Notification Center** |
| ![Battery menu](assets/screenshots/battery.png) | ![Notification Center with an example message](assets/screenshots/notifications.png) |
| **Power Menu** | **Kitty ANSI palette** |
| ![Power menu](assets/screenshots/power.png) | ![Kitty showing the sixteen ANSI colors](assets/screenshots/kitty-ansi.png) |

[Clean desktop](assets/screenshots/desktop-clean.png)

</details>

## Features

- Per-output panel and wallpaper, with workspace indicators, tray and a calendar.
- Searchable application launcher with favorites, recent entries and calculator input.
- Notification toasts and an in-session archive with Do Not Disturb.
- Dedicated menus for audio, brightness, battery, network and Bluetooth. The audio menu can route PipeWire streams and switch supported ports and profiles.
- Wallpaper Picker, four theme modes, optional external colors and configurable color transitions.
- On-screen volume and brightness feedback, a power menu, and Hypridle integration with Hyprlock as the default locker.

## Chroma Integration

[Chroma](https://github.com/kuroki727/chroma) is a separate open-source color engine by the Fieldnote author. Fieldnote uses the desktop CLI tested with Chroma 0.4.0 for versioned palettes with semantic colors for surfaces, text, controls and status, plus a 16-color ANSI palette.

| Mode | Color source |
| --- | --- |
| Dynamic | Extracts accents and derives surfaces from a PNG or JPEG wallpaper. |
| Preset | Uses a built-in or user-supplied Chroma theme. |
| Hybrid | Keeps preset surfaces and text and derives accents from a PNG or JPEG wallpaper. |
| Custom | Derives semantic roles from `#RRGGBB` values for the background, surface, foreground and accent. |

The shell interpolates semantic colors during live changes. **Restore previous theme** restores the last saved palette and its appearance settings while keeping the selected wallpaper. External adapters are opt-in.

| Adapter | Current behavior |
| --- | --- |
| Hyprland | Updates the active and inactive border colors through Lua IPC. The Lua profile reads those colors at startup. Both values were checked in a running Hyprland 0.57.2 session. |
| Kitty | New terminals launched through Fieldnote load the generated config. The foreground, background, cursor, selection and 16 ANSI colors were checked in a running Kitty instance. |
| Hyprlock | When enabled, the launcher colors the temporary Hyprlock configuration for the next lock. The config transformation is covered by a fixture test. An authenticated lock was outside the Chroma integration test. |
| GTK and Fuzzel | Write optional fragments for manual import in compatible configs. |
| btop | The Integrations button immediately applies the current Chroma palette and follows subsequent palette changes in all four modes. |
| Obsidian | Writes a local CSS snippet and follows committed palettes and wallpaper-driven changes. Turning it off deactivates only the Chroma snippet. |
| Telegram Desktop | Regenerates a local theme for all four palette modes and can sync the desktop wallpaper as the chat background. |

In **Appearance → Integrations**, choose **btop · On** to synchronize btop
colors. **btop · Off** stops future writes and leaves the last theme selected.
The button is disabled when btop is unavailable. In btop 1.4.8, press **Ctrl+R**
to read the updated theme in an open instance. Chroma's `btop rollback` command
restores the latest btop file changes from its backup journal.

Configure the vault in Chroma’s local `obsidian.toml`, then open
**Appearance → Integrations → Obsidian · On**. The switch applies the current
palette and stays on across shell restarts. Chroma keeps the selected Obsidian
theme and other CSS snippets. If either the application or vault is unavailable,
hover over the disabled button for the reason. Git-synced vaults need the
exclusions and device migration described in the
[Chroma Obsidian guide](https://github.com/kuroki727/chroma/blob/main/docs/OBSIDIAN.md).

Enable **Telegram Desktop · On** in **Appearance → Integrations**, then select
**Copy Telegram theme path** under the switch. In Telegram Desktop go to **Settings → Chat Settings →
Chat wallpaper → Choose from file**, paste the path and confirm **Keep Changes** once.
A user verified the integration on Telegram Desktop 7.4.7 on Arch Linux with
Hyprland. The client watches the selected local file and can reload it without
a restart. If a client misses an update, choose the file again.
The nested **Sync chat wallpaper** setting is on by default and uses the global
Fieldnote wallpaper. Turn it off to keep syncing colors alone. Telegram may return to its
default chat wallpaper when the embedded image is removed.
Turning off **Telegram Desktop** hides both controls and stops color and wallpaper
updates. Fieldnote remembers your wallpaper setting when you turn Telegram back
on. To restore your previous theme,
select it in Telegram's Chat Settings. To undo a generated file update, run
`chroma telegram rollback`. If needed, choose the restored file again.

Build Chroma from a revision that provides the desktop palette CLI and all three
integration commands. The published `v0.3.0` tag predates them.

```bash
git clone https://github.com/kuroki727/chroma.git
cd chroma
cargo build --release --locked
chroma_bin="${XDG_BIN_HOME:-$HOME/.local/bin}/chroma"
target/release/chroma desktop catalog >/dev/null &&
  target/release/chroma btop --help >/dev/null &&
  target/release/chroma obsidian --help >/dev/null &&
  target/release/chroma telegram --help >/dev/null &&
  install -Dm755 target/release/chroma "$chroma_bin"
```

The bridge checks `FIELDNOTE_CHROMA`, then `PATH`, then `${XDG_BIN_HOME:-$HOME/.local/bin}/chroma`. Set `FIELDNOTE_CHROMA` in the session environment to select an alternate executable. If the engine is unavailable, the shell can use a saved palette or the built-in fallback; generation and catalog actions require Chroma.

## Requirements

Arch Linux is the tested environment. The desktop integration was tested with Hyprland 0.57.2, Quickshell 0.3.2 and Qt 6.12.1. Fieldnote uses the Hyprland Lua API. The [package list](scripts/packages) covers the session, applications, media services and fonts. Network and Bluetooth menus depend on the corresponding services, and hardware-dependent controls appear where supported. Chroma is optional for the built-in appearance.

## Installation

Clone into a location you intend to keep. Run the installer as your regular user after reviewing the [installation and rollback guide](INSTALL.md). It links the Fieldnote Hyprland profile and warns before replacing existing configuration entries, preserving originals in XDG state.

```bash
git clone https://github.com/kuroki727/FieldnoteShell.git
cd FieldnoteShell
./install.sh
./doctor.sh
```

Use `./install.sh --packages` to install missing packages with an Arch system upgrade, or `./install.sh --stage` to link configs with the package check skipped. From outside the Hyprland session, `./rollback.sh` restores the saved configuration.

## Configuration

| Location | Purpose |
| --- | --- |
| `${XDG_CONFIG_HOME:-$HOME/.config}/fieldnote/settings.json` | Wallpaper directory and selection, per-output overrides, panel and general shell preferences. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/fieldnote/theme/` | Bridge-managed `active.json` and `previous.json` with Appearance settings and semantic palettes. |
| `${XDG_DATA_HOME:-$HOME/.local/share}/fieldnote/generated/` | Optional `hyprland.colors`, `kitty.conf`, `gtk.css` and `fuzzel.ini`. Hyprlock config is prepared at launch. |
| `${XDG_CONFIG_HOME:-$HOME/.config}/chroma/palettes/` | User-supplied Chroma presets. |
| `${XDG_CACHE_HOME:-$HOME/.cache}/chroma/desktop-v1/` | Chroma wallpaper analysis cache. |

See [configuration examples and adapter setup](INSTALL.md#configuration) for wallpaper paths, shell settings and Hyprland profile wiring.

## Wallpaper Picker

Press **Super+W** to open the picker. Filter by filename, select a thumbnail and click **Preview colors** to inspect the palette. Click a thumbnail or press **Enter** to apply it. The picker can display PNG, JPEG and WebP; wallpaper-based palette generation supports PNG and JPEG. Use **Appearance** in the picker to change how colors are generated.

## Appearance & Themes

Open **Appearance** from the picker or run `./scripts/fieldnote appearance` in the session. Choose a mode and press **Apply**. Dynamic and Hybrid offer style and accent controls; Dynamic also exposes surface brightness. The panel includes transition duration, automatic wallpaper-based updates, adapter toggles and rollback. Import and export use an absolute path to a theme JSON file. Import preserves the machine's adapter choices.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| Super+D | Launcher |
| Super+W | Wallpaper Picker |
| Super+Enter | Kitty |
| Super+N | Notifications |
| Super+Shift+R | Reload Fieldnote Shell |
| Super+1–9 | Select a workspace |

See the [full keyboard reference](KEYBINDINGS.md).

## Architecture

Quickshell runs the QML shell and exposes IPC for the Hyprland bindings. A single ThemeService coordinates the Python CLI bridge, which asks Chroma to render palettes and commits accepted documents. The QML theme supplies shared color roles and transitions across desktop surfaces. See the [architecture guide](ARCHITECTURE.md).

## Troubleshooting

- Run `./doctor.sh` to inspect installed packages, session links and IPC. Session logs live under `${XDG_STATE_HOME:-$HOME/.local/state}/fieldnote/`.
- Use `qs list --all` to locate the active shell config and `qs log -p <config>` for QML diagnostics.
- If Appearance cannot render, run `chroma desktop catalog` or call the configured binary directly. Check that the selected wallpaper is a readable PNG or JPEG when using Dynamic or Hybrid.
- If a Lua config fails, run `Hyprland --verify-config --config "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"` and check your installed Hyprland version.

## Development

Run `./validate.sh` on the tested Arch environment for QML parsing, offscreen Qt Quick tests, shell and Lua checks, and fixture tests for audio, theming, installation and rollback. GitHub Actions uses `./validate.sh --portable` for the checks that can run without a desktop stack. See the [validation guide](VALIDATION.md).

## Credits

Fieldnote Shell and [Chroma](https://github.com/kuroki727/chroma) are maintained by [kuroki727](https://github.com/kuroki727). Fieldnote uses [Quickshell](https://quickshell.org/), [Hyprland](https://hypr.land/) and Adwaita fonts and symbolic icons from the GNOME project.

## License

[MIT](LICENSE).
