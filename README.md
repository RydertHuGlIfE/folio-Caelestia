# folio-Caelestia

One-command source builder and installer for Omarchy's **Folio** file manager (`omacom/folio`) on **Caelestia / Hyprland** with automatic live theme syncing.

## Features
- Clones and builds `https://github.com/omacom/folio` directly from source (`makepkg -si` / Meson) with no AUR helper required
- Live syncs Caelestia color scheme changes (`~/.local/state/caelestia/scheme.json`) into `~/.local/state/omarchy/current/theme/colors.toml` via a systemd user path watcher
- Sets Folio as the default `inode/directory` handler and `org.freedesktop.impl.portal.FileChooser` portal
- Binds `SUPER + E` to launch `folio` across Caelestia (`keybinds.lua`/`keybinds.conf`) or vanilla `hyprland.conf`

## Install
```bash
git clone [https://github.com/RydertHuGlIfE/folio-Caelestia.git](https://github.com/RydertHuGlIfE/folio-Caelestia.git)
cd folio-Caelestia
chmod +x install.sh
./install.sh
