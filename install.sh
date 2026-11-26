#!/bin/sh
# ==============================================================================
#  Spotify for FreeBSD Installer
#  Brings the Official Spotify Desktop Client to FreeBSD via Linuxulator (Rocky 9)
#  Author: Mochamad Syaiful Anwar (mosyans)
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo "${CYAN}"
echo "======================================================================"
echo "          Official Spotify Desktop Client for FreeBSD                 "
echo "        Powered by FreeBSD Linuxulator & Hardware Acceleration Fix     "
echo "======================================================================"
echo "${NC}"

# 1. System Checks
if [ "$(uname -s)" != "FreeBSD" ]; then
    echo "${RED}[ERROR] This installer is only for FreeBSD systems!${NC}"
    exit 1
fi

if [ "$(uname -m)" != "amd64" ]; then
    echo "${RED}[ERROR] Spotify requires an amd64 (x86_64) architecture.${NC}"
    exit 1
fi

if [ "$(id -u)" -ne 0 ]; then
    SUDO="sudo"
    if ! command -v sudo >/dev/null 2>&1; then
        echo "${RED}[ERROR] Please run this script as root or install sudo.${NC}"
        exit 1
    fi
else
    SUDO=""
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TEMP_DIR="/tmp/spotify-freebsd-install"
mkdir -p "$TEMP_DIR"

# 2. Kernel Module & Linuxulator Check
echo "${BLUE}[1/7] Enabling and verifying FreeBSD Linuxulator...${NC}"
$SUDO sysrc linux_enable="YES" >/dev/null

if ! kldstat -m linux >/dev/null 2>&1; then
    echo "  Loading kernel module: linux"
    $SUDO kldload linux || true
fi

if ! kldstat -m linux64 >/dev/null 2>&1; then
    echo "  Loading kernel module: linux64"
    $SUDO kldload linux64 || true
fi

# 3. Required FreeBSD Packages
echo "${BLUE}[2/7] Installing required FreeBSD host packages...${NC}"
$SUDO pkg install -y linux_base-rl9 rpm2cpio curl python3 ca_root_nss

# 4. Networking & DNS Configuration in Linuxulator
echo "${BLUE}[3/7] Optimizing network and DNS for Linuxulator...${NC}"
$SUDO mkdir -p /compat/linux/etc

# Prioritize IPv4 in glibc to prevent CEF API hangs
echo "precedence ::ffff:0:0/96 100" | $SUDO tee /compat/linux/etc/gai.conf >/dev/null

# Ensure valid DNS if missing
if [ ! -s /compat/linux/etc/resolv.conf ]; then
    printf "nameserver 1.1.1.1\nnameserver 8.8.8.8\n" | $SUDO tee /compat/linux/etc/resolv.conf >/dev/null
fi

# 5. Linux Dependencies (libatomic & libcurl-gnutls)
echo "${BLUE}[4/7] Ensuring Linuxulator glibc shared libraries...${NC}"
$SUDO mkdir -p /compat/linux/usr/lib64

# Symlink libcurl-gnutls.so.4
if [ ! -e /compat/linux/usr/lib64/libcurl-gnutls.so.4 ]; then
    $SUDO ln -s libcurl.so.4 /compat/linux/usr/lib64/libcurl-gnutls.so.4
    echo "  Created symlink: libcurl-gnutls.so.4 -> libcurl.so.4"
fi

# Install libatomic if missing
if [ ! -f /compat/linux/usr/lib64/libatomic.so.1 ]; then
    echo "  Downloading libatomic from Rocky Linux mirror..."
    LIBATOMIC_RPM="libatomic-11.5.0-17.el9_9.x86_64.rpm"
    curl -fsSL -o "$TEMP_DIR/$LIBATOMIC_RPM" "https://download.rockylinux.org/pub/rocky/9/BaseOS/x86_64/os/Packages/l/$LIBATOMIC_RPM"
    (cd /compat/linux && rpm2cpio "$TEMP_DIR/$LIBATOMIC_RPM" | $SUDO cpio -idmv >/dev/null 2>&1)
    echo "  Installed: libatomic.so.1"
fi

# 6. Download & Extract Official Spotify Desktop Client
echo "${BLUE}[5/7] Downloading and extracting Spotify Desktop client...${NC}"
SPOTIFY_DEB_URL="https://repo.linuxliteos.com/linuxlite/pool/main/s/spotify-client/spotify-client_1.2.18.999.g9b38fc27_amd64.deb"
SPOTIFY_DEB="$TEMP_DIR/spotify-client_1.2.18.deb"

if [ ! -f /compat/linux/usr/share/spotify/spotify ]; then
    echo "  Downloading Spotify 1.2.18 deb package..."
    curl -fsSL -o "$SPOTIFY_DEB" "$SPOTIFY_DEB_URL"
    echo "  Extracting to /compat/linux..."
    (
        cd "$TEMP_DIR"
        ar -x "$SPOTIFY_DEB"
        if [ -f data.tar.xz ]; then
            $SUDO tar -xf data.tar.xz -C /compat/linux/
        elif [ -f data.tar.zst ]; then
            $SUDO zstd -d -c data.tar.zst | $SUDO tar -xf - -C /compat/linux/
        elif [ -f data.tar.gz ]; then
            $SUDO tar -xf data.tar.gz -C /compat/linux/
        fi
    )
    echo "  Spotify binaries extracted successfully."
else
    echo "  Spotify binary already present in /compat/linux/usr/share/spotify/spotify."
fi

# 7. Patch Spotify XPUI (Offline Bug & Search Fix)
echo "${BLUE}[6/7] Patching Spotify XPUI (Fixing Linuxulator Offline / Search bug)...${NC}"
$SUDO python3 "$SCRIPT_DIR/scripts/patch_xpui.py" /compat/linux/usr/share/spotify/Apps/xpui.spa

# 8. Install Wrapper, Desktop File, and Icons
echo "${BLUE}[7/7] Installing desktop integrations and launcher...${NC}"
$SUDO install -m 755 "$SCRIPT_DIR/bin/spotify" /usr/local/bin/spotify
$SUDO install -m 644 "$SCRIPT_DIR/share/spotify.desktop" /usr/local/share/applications/spotify.desktop

# User-level launcher symlink for standard PATH
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
install -m 755 "$SCRIPT_DIR/bin/spotify" "$HOME/.local/bin/spotify"
install -m 644 "$SCRIPT_DIR/share/spotify.desktop" "$HOME/.local/share/applications/spotify.desktop"

# Icons installation
for size in 16 22 24 32 48 64 128 256 512; do
    ICON_SRC="$SCRIPT_DIR/share/icons/spotify-linux-$size.png"
    ICON_DEST="/usr/local/share/icons/hicolor/${size}x${size}/apps/spotify-client.png"
    if [ -f "$ICON_SRC" ]; then
        $SUDO mkdir -p "/usr/local/share/icons/hicolor/${size}x${size}/apps"
        $SUDO install -m 644 "$ICON_SRC" "$ICON_DEST"
    fi
done

# Clean up
rm -rf "$TEMP_DIR"

echo "${GREEN}"
echo "======================================================================"
echo "    [SUCCESS] Spotify Desktop Client installed successfully!         "
echo "======================================================================"
echo "${NC}"
echo "You can now launch Spotify via:"
echo "  1. Typing 'spotify' in terminal"
echo "  2. Your desktop app launcher (Rofi, Wofi, dmenu, KDE/GNOME/XFCE)"
echo ""
echo "Enjoy your music on FreeBSD!"
