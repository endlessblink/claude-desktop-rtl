#!/usr/bin/env bash
# Install a KDE/GNOME desktop shortcut for the Claude Desktop RTL/Hebrew fix.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER="$SCRIPT_DIR/fix-claude-desktop-rtl.sh"
DESKTOP_DIR="${XDG_DESKTOP_DIR:-$HOME/Desktop}"
DESKTOP_FILE="$DESKTOP_DIR/Fix Claude Desktop RTL.desktop"

mkdir -p "$DESKTOP_DIR"
chmod +x "$LAUNCHER" "$SCRIPT_DIR/patch-claude-rtl.sh"

cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Fix Claude Desktop RTL
Comment=Patch Claude Desktop CSS for Hebrew, mixed Hebrew/English, and English
Exec=$LAUNCHER
Icon=preferences-desktop-locale
Terminal=false
Categories=Utility;Development;
StartupNotify=true
X-KDE-Trusted=true
EOF

chmod +x "$DESKTOP_FILE"

echo "Installed desktop launcher: $DESKTOP_FILE"
