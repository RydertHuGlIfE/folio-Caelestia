# folio-Caelestia

One-command source builder and installer for Omarchy's **Folio** file manager (`omacom/folio`) on **Caelestia / Hyprland** with automatic live theme syncing.

One-command source builder and installer for Omarchy\x27s **Folio** file manager (`omacom/folio`) on **Caelestia / Hyprland** with automatic live theme syncing.

## Features
- Clones and builds `https://github.com/omacom/folio` directly from source using CMake and Ninja
- Live syncs Caelestia color scheme changes (`~/.local/state/caelestia/scheme.json`) into `~/.local/state/omarchy/current/theme/colors.toml` via a systemd user path watcher
- Sets Folio as the default `inode/directory` handler and `org.freedesktop.impl.portal.FileChooser` portal

## Install
```bash
git clone [https://github.com/RydertHuGlIfE/folio-Caelestia.git](https://github.com/RydertHuGlIfE/folio-Caelestia.git)
cd folio-Caelestia
chmod +x install.sh
./install.sh
```

After this You can use "folio" in terminal or bind it with your keybinds to start using :D
