#!/usr/bin/env bash
# Project Amati Launcher — Steam Deck / SteamOS Installer
# Downloads the latest AppImage release, installs desktop & icon entries,
# and registers it so it appears in Steam (Desktop + Gaming Mode).

set -euo pipefail

REPO="haa-gg/project-amati"
APP_DIR="$HOME/Applications"
APPIMAGE_PATH="$APP_DIR/Project-Amati-Launcher.AppImage"
ICON_DIR="$HOME/.local/share/icons/hicolor/256x256/apps"
ICON_PATH="$ICON_DIR/project-amati-launcher.png"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/project-amati-launcher.desktop"

echo "=== Project Amati Launcher — Steam Deck Installer ==="

mkdir -p "$APP_DIR" "$ICON_DIR" "$DESKTOP_DIR"

echo "[1/4] Fetching latest release metadata from GitHub ($REPO)..."
ASSET_INFO="$(
  curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" | python3 -c '
import json, sys
data = json.load(sys.stdin)
tag = data.get("tag_name", "latest")
urls = [a["browser_download_url"] for a in data.get("assets", []) if a.get("name", "").endswith(".AppImage")]
if not urls:
    sys.exit("ERROR: No .AppImage asset found in latest release.")
print(tag)
print(urls[0])
'
)"
TAG="$(echo "$ASSET_INFO" | sed -n '1p')"
DOWNLOAD_URL="$(echo "$ASSET_INFO" | sed -n '2p')"

echo "[2/4] Downloading $TAG AppImage..."
TMP_PATH="${APPIMAGE_PATH}.tmp"
curl -fL --progress-bar "$DOWNLOAD_URL" -o "$TMP_PATH"
chmod +x "$TMP_PATH"
mv -f "$TMP_PATH" "$APPIMAGE_PATH"
echo "Installed AppImage to: $APPIMAGE_PATH"

echo "[3/4] Installing launcher icon and desktop entry..."
curl -fsSL "https://projectamati.com/favicon.png" -o "$ICON_PATH" || true

cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Name=Project Amati Launcher
Comment=Minecraft Commercial QA & Live-Ops Launcher
Exec="$APPIMAGE_PATH" --no-sandbox %U
Icon=${ICON_PATH}
Terminal=false
Type=Application
Categories=Game;
StartupNotify=true
EOF
chmod +x "$DESKTOP_FILE"

if [ -d "$HOME/Desktop" ]; then
  cp -f "$DESKTOP_FILE" "$HOME/Desktop/Project Amati Launcher.desktop"
  chmod +x "$HOME/Desktop/Project Amati Launcher.desktop"
fi

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
fi

echo "[4/4] Adding Project Amati Launcher to Steam..."
if command -v steamos-add-to-steam >/dev/null 2>&1; then
  steamos-add-to-steam "$DESKTOP_FILE" >/dev/null 2>&1 || true
  echo "Registered with steamos-add-to-steam!"
elif pgrep -x steam >/dev/null 2>&1 && command -v xdg-open >/dev/null 2>&1; then
  ENCODED_TARGET="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$DESKTOP_FILE")"
  xdg-open "steam://addnonsteamgame/${ENCODED_TARGET}" >/dev/null 2>&1 || true
  echo "Triggered Steam 'Add Non-Steam Game' dialog."
else
  echo "Note: Steam does not appear to be running in Desktop Mode right now."
fi

echo ""
echo "Done! ($TAG)"
echo "If it is not yet in your Steam Library:"
echo "  1. Open Steam (Desktop Mode) -> Games -> Add a Non-Steam Game to My Library..."
echo "  2. Select 'Project Amati Launcher' (it is already in your app list)"
echo "  3. Switch back to Gaming Mode and launch Project Amati Launcher!"
