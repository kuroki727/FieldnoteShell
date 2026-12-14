# Installation and configuration

## Release archive

Download the versioned runtime archive and `SHA256SUMS` from the same GitHub release. Verify the archive with `sha256sum -c SHA256SUMS`, then unpack it into a permanent directory and run `./install.sh` from there. Check the version with `./scripts/fieldnote --version`.

For an archive-based upgrade, work outside the Hyprland session. Unpack the new archive beside the current directory. Copy any optional `assets/local` files and locally edited profile files you still need into the new directory. Rename the current directory to a backup, then move the new directory to the original path and rerun `./install.sh`. The managed links still resolve at the same path and Fieldnote settings and palettes remain under XDG Config and State. To roll back the upgrade, restore the previous directory at the original path and rerun its installer. To remove Fieldnote and restore the pre-install configuration, use `./uninstall.sh`.

For a Git-based installation, update the existing checkout to the release tag after backing up or committing any edits. Keep the checkout at its existing path.

Arch Linux is the validation environment. Artix Linux has not been tested. The power menu currently invokes systemctl for suspend, reboot and shutdown, and the idle configuration uses loginctl before suspend. The shell requires the components listed in `scripts/packages` and a compatible Hyprland/Quickshell session. Use Chroma 0.4.0 for the complete optional integration set. Fieldnote uses its fallback palette when Chroma is unavailable.

## Install or roll back

On Arch Linux, review [the package list](scripts/packages) and run `./install.sh` as your desktop user. The normal command checks installed packages. The explicit `--packages` option invokes `sudo pacman -Syu --needed` and can upgrade the system. The `--stage` option prepares the links and snapshots while skipping package installation and checks.

Run installation outside Hyprland if you want to avoid changing the config watched by an active session. Keep the checkout in place after installation. The installer manages five entries under `${XDG_CONFIG_HOME:-$HOME/.config}`:

- `hypr/fieldnote-project` points to the checkout.
- `hypr/hyprland.lua` loads the Fieldnote Lua modules through that link.
- `hypr/hypridle.conf` and `hypr/hyprlock.conf` configure the idle daemon and default locker.
- `xdg-desktop-portal/hyprland-portals.conf` routes file dialogs to GTK and screen casting and screenshots to Hyprland.
- The Hyprland session defaults `QT_QPA_PLATFORMTHEME` to `xdgdesktopportal` for Qt builds with that plugin and exports it for D-Bus-activated apps. An existing platform theme override takes precedence. Restart the session and reopen apps after updating this setting. Firefox uses the portal by default when available.

The installer warns before replacing existing entries and saves the originals under `${XDG_STATE_HOME:-$HOME/.local/state}/fieldnote/original`. It refuses to replace real directories or overwrite entries changed since installation on a repeat run. The user's existing Fieldnote settings are retained.

Verify the config with `Hyprland --verify-config --config "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"`, then start a Hyprland session. The included profile has a generic output rule and explicit examples for `eDP-1` and `HDMI-A-2` in `hypr/monitors.lua`. Review the output layout and the focus rule in `hypr/autostart.lua` for your displays before using this profile. The input profile enables US and Russian layouts by default.

From outside the Hyprland session, run `./rollback.sh` or `./uninstall.sh`. Rollback checks link ownership before restoring the originals. The repository, personal settings, packages and archived snapshot are retained.

## Configuration

A fresh installation can start with defaults. The shell reads `${XDG_CONFIG_HOME:-$HOME/.config}/fieldnote/settings.json`. This example contains only general defaults:

```json
{
  "panel": true,
  "reducedMotion": false,
  "wallpaperDirectory": "Pictures/wallpapers",
  "wallpaper": "",
  "wallpapersByOutput": {}
}
```

`wallpaperDirectory` accepts an absolute path or a path relative to the home directory. Set `wallpaper` to an absolute image path, or leave it empty to use the optional local background or the solid surface color. Map Hyprland output names to absolute image paths in `wallpapersByOutput` for per-output overrides. Wallpaper Picker applies a common image and clears those overrides. `interfaceFontFile` can optionally point to a local font file. Launcher favorites and recent applications are maintained locally by the shell.

Appearance preferences and palettes are stored separately under XDG State. Use the Appearance UI to choose the mode, preset, style, controls, transition and adapters. For engine detection, installation and the full file paths, see [Chroma Integration](README.md#chroma-integration) and [Configuration](README.md#configuration).

### External adapters

Enable adapters in **Appearance → Integrations**, then press **Apply**.

- Hyprland uses the generated border colors immediately through IPC and reads them again when loading `hypr/appearance.lua`.
- Kitty automatically uses the generated fragment at the next launch through `./scripts/fieldnote terminal`. Other Kitty profiles can include the generated `kitty.conf` explicitly.
- Hyprlock uses a temporary configuration at the next lock through Fieldnote. The base file remains in `hypr/hyprlock.conf`.
- Neovim requires a Chroma build that supports `chroma neovim status` and the optional Neovim runtime from the same checkout. Load the runtime after your usual colorscheme, then use **Integrations** in the Appearance header to find **Neovim**. Palette and wallpaper commits update running editors. Turning the integration off restores the previous colorscheme in each configured editor. [Chroma Neovim setup](https://github.com/kuroki727/chroma/blob/main/docs/NEOVIM.md)
- GTK 3 and GTK 4 read the same generated stylesheet. After the first Apply, add an `@import url("...");` at the top of each user stylesheet (`gtk-3.0/gtk.css` and `gtk-4.0/gtk.css` under `${XDG_CONFIG_HOME:-$HOME/.config}`). Use the absolute path to `${XDG_DATA_HOME:-$HOME/.local/share}/fieldnote/generated/gtk.css`. Palette changes and rollback rewrite the fragment. Disabling GTK clears it. GTK does not guarantee that running apps reload imported CSS. Open a new application process if existing windows keep their old colors. Applications with their own stylesheets may still draw some controls with their own colors.
- Add an `include` for the generated `fuzzel.ini` in your Fuzzel config.

## Session recovery

Use `./scripts/fieldnote reload` for a running Fieldnote instance. If the session manager is absent, `./scripts/session-tools` starts it from the current Hyprland session. The session log is at `${XDG_STATE_HOME:-$HOME/.local/state}/fieldnote/session.log`.

Hyprlock is the default backend. The experimental Quickshell locker requires Wayland session-lock, PAM and `/etc/pam.d/hyprlock`. Use `./scripts/fieldnote panel lock-preview` for a visual preview. Test authenticated locking in an isolated session before opting in.
