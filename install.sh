#!/usr/bin/env bash
set -euo pipefail

BIN_DIR="$HOME/.local/bin"
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
HYPR_DIR="$HOME/.config/hypr"
PORTAL_DIR="$HOME/.config/xdg-desktop-portal"
BUILD_DIR="$(mktemp -d /tmp/folio-build-XXXXXX)"
trap 'rm -rf "$BUILD_DIR"' EXIT

echo "[1/5] Building and installing Folio from https://github.com/omacom/folio..."
sudo pacman -S --needed --noconfirm git base-devel

git clone --depth 1 https://github.com/omacom/folio.git "$BUILD_DIR/folio"
cd "$BUILD_DIR/folio"

sudo pacman -S --needed --noconfirm cmake ninja qt6-base qt6-declarative qt6-wayland layer-shell-qt
cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build build -j"$(nproc)"
sudo cmake --install build

echo "[2/5] Setting up live Caelestia -> Omarchy colors.toml sync..."
mkdir -p "$BIN_DIR" "$SYSTEMD_USER_DIR" "$HOME/.local/state/omarchy/current/theme"

cat << 'PYEOF' > "$BIN_DIR/caelestia-to-folio.py"
#!/usr/bin/env python3
import json
from pathlib import Path

home = Path.home()
scheme_path = home / ".local/state/caelestia/scheme.json"
out_path = home / ".local/state/omarchy/current/theme/colors.toml"
out_path.parent.mkdir(parents=True, exist_ok=True)

def norm(val, fallback):
    if not isinstance(val, str) or not val.strip():
        return fallback
    s = val.strip()
    return s if s.startswith("#") else f"#{s}"

c = {}
if scheme_path.exists():
    try:
        data = json.loads(scheme_path.read_text(encoding="utf-8"))
        c = data.get("colours", data.get("colors", data)) if isinstance(data, dict) else {}
    except Exception:
        c = {}

bg = norm(c.get("surface") or c.get("background") or c.get("base"), "#121317")
fg = norm(c.get("onSurface") or c.get("foreground") or c.get("text"), "#e3e2e8")
accent = norm(c.get("primary") or c.get("accent"), "#a8c8ff")
sel_bg = norm(c.get("secondaryContainer") or c.get("surfaceContainerHigh") or accent, "#264777")
sel_fg = norm(c.get("onSecondaryContainer") or c.get("onPrimary") or fg, "#d6e3ff")
border = norm(c.get("outlineVariant") or c.get("outline") or accent, "#434750")

toml = f"""accent = "{accent}"
cursor = "{accent}"
foreground = "{fg}"
background = "{bg}"
selection_foreground = "{sel_fg}"
selection_background = "{sel_bg}"

color0 = "{norm(c.get('term0'), bg)}"
color1 = "{norm(c.get('term1') or c.get('error'), '#ffb4ab')}"
color2 = "{norm(c.get('term2'), '#a6d396')}"
color3 = "{norm(c.get('term3'), '#e5c18d')}"
color4 = "{norm(c.get('term4'), accent)}"
color5 = "{norm(c.get('term5'), '#d2bcfd')}"
color6 = "{norm(c.get('term6'), '#8ad3d6')}"
color7 = "{norm(c.get('term7'), fg)}"
color8 = "{norm(c.get('term8'), border)}"
color9 = "{norm(c.get('term9') or c.get('error'), '#ffb4ab')}"
color10 = "{norm(c.get('term10'), '#a6d396')}"
color11 = "{norm(c.get('term11'), '#e5c18d')}"
color12 = "{norm(c.get('term12'), accent)}"
color13 = "{norm(c.get('term13'), '#d2bcfd')}"
color14 = "{norm(c.get('term14'), '#8ad3d6')}"
color15 = "{norm(c.get('term15'), fg)}"

[menu]
border = "{accent}"
selected-border = "{accent}"
"""

out_path.write_text(toml, encoding="utf-8")
PYEOF

chmod +x "$BIN_DIR/caelestia-to-folio.py"
"$BIN_DIR/caelestia-to-folio.py"

cat << 'SVCEOF' > "$SYSTEMD_USER_DIR/folio-caelestia-sync.service"
[Unit]
Description=Sync Caelestia color scheme to Omarchy colors.toml

[Service]
Type=oneshot
ExecStart=%h/.local/bin/caelestia-to-folio.py
SVCEOF

cat << 'PATHEOF' > "$SYSTEMD_USER_DIR/folio-caelestia-sync.path"
[Unit]
Description=Watch Caelestia scheme.json for theme changes

[Path]
PathChanged=%h/.local/state/caelestia/scheme.json
PathModified=%h/.local/state/caelestia/scheme.json

[Install]
WantedBy=default.target
PATHEOF

systemctl --user daemon-reload
systemctl --user enable --now folio-caelestia-sync.path

echo "[3/5] Setting Folio as default file manager & XDG FileChooser portal..."
xdg-mime default folio.desktop inode/directory 2>/dev/null || true
mkdir -p "$PORTAL_DIR"
cat << 'PORTEOF' > "$PORTAL_DIR/hyprland-portals.conf"
[preferred]
default=hyprland;gtk
org.freedesktop.impl.portal.FileChooser=folio
PORTEOF
systemctl --user restart xdg-desktop-portal.service 2>/dev/null || true

echo "[4/5] Optional SUPER + E Keybind Setup"
TARGET_KEYBIND_FILE=""
if [[ -f "$HYPR_DIR/hyprland/keybinds.lua" ]]; then
  TARGET_KEYBIND_FILE="$HYPR_DIR/hyprland/keybinds.lua"
elif [[ -f "$HYPR_DIR/hyprland/keybinds.conf" ]]; then
  TARGET_KEYBIND_FILE="$HYPR_DIR/hyprland/keybinds.conf"
elif [[ -f "$HYPR_DIR/hyprland.conf" ]]; then
  TARGET_KEYBIND_FILE="$HYPR_DIR/hyprland.conf"
fi

if [[ -n "$TARGET_KEYBIND_FILE" ]]; then
  echo "Detected keybinds file: $TARGET_KEYBIND_FILE"
  echo "Note: In Caelestia setups, keybinds are stored in ~/.config/hypr/hyprland/keybinds.lua."
  echo "If your keybinds are in this path, this option will append the SUPER + E binding for folio."
  read -r -p "Do you want to bind SUPER + E to folio in $TARGET_KEYBIND_FILE? [y/N]: " BIND_REPLY
  if [[ "$BIND_REPLY" =~ ^[Yy]$ ]]; then
    if [[ "$TARGET_KEYBIND_FILE" == *.lua ]]; then
      if ! grep -Fq '"folio"' "$TARGET_KEYBIND_FILE"; then
        printf '\ncreate_bind("SUPER + E", hl.dsp.exec_cmd("folio"))\n' >> "$TARGET_KEYBIND_FILE"
        echo "  -> Added create_bind(\"SUPER + E\", hl.dsp.exec_cmd(\"folio\")) to $TARGET_KEYBIND_FILE"
      else
        echo "  -> folio is already present in $TARGET_KEYBIND_FILE, skipping."
      fi
    else
      if ! grep -Fq "exec, folio" "$TARGET_KEYBIND_FILE"; then
        printf '\nbind = SUPER, E, exec, folio\n' >> "$TARGET_KEYBIND_FILE"
        echo "  -> Added bind = SUPER, E, exec, folio to $TARGET_KEYBIND_FILE"
      else
        echo "  -> folio is already present in $TARGET_KEYBIND_FILE, skipping."
      fi
    fi
  else
    echo "  -> Skipped keybind setup. You can bind 'folio' manually anytime."
  fi
else
  echo "  -> No Hyprland keybinds file found. Bind 'folio' manually in your config."
fi

echo "[5/5] Reloading Hyprland..."
command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
echo "Done! Folio is built, installed, and synced with your Caelestia color scheme."
