#!/bin/sh
# ==============================================================================
#  Spotify for FreeBSD Uninstaller
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

if [ "$(id -u)" -ne 0 ]; then
    SUDO="sudo"
else
    SUDO=""
fi

echo "Removing Spotify Desktop from FreeBSD..."

$SUDO rm -rf /compat/linux/usr/share/spotify
$SUDO rm -f /usr/local/bin/spotify
$SUDO rm -f /usr/local/share/applications/spotify.desktop
rm -f "$HOME/.local/bin/spotify"
rm -f "$HOME/.local/share/applications/spotify.desktop"

# Remove icons
for size in 16 22 24 32 48 64 128 256 512; do
    $SUDO rm -f "/usr/local/share/icons/hicolor/${size}x${size}/apps/spotify-client.png"
done

echo "${GREEN}Spotify uninstalled successfully.${NC}"
echo "User cache and configs remain in ~/.config/spotify and ~/.cache/spotify."
echo "To remove them, run: rm -rf ~/.config/spotify ~/.cache/spotify"
