# Spotify Desktop for FreeBSD

Automated installer and compatibility patches to run the official desktop client on **FreeBSD 14 / 15 (amd64)** via the 64-bit Linuxulator (`linux_base-rl9`).

---

## Features
- **Official Desktop UI**: Full desktop client experience, not a web wrapper.
- **PulseAudio & OSS Audio**: Seamless playback routing with no audio buffer lag.
- **Search & Browse Fix**: Integrated patch for Chromium Embedded Framework (CEF) in Linuxulator that fixes network state detection and infinite search loading.
- **Optimized for Hardware**: Configured software rasterizer fallbacks to run smoothly on both integrated graphics and dedicated GPUs.
- **Desktop Integration**: Automatic installation of icons, `.desktop` entry, and terminal launcher.

---

## Requirements
- FreeBSD 14.x or 15.x (`amd64`)
- Standard root / `sudo` privileges
- PulseAudio or PipeWire audio server configured

---

## Quick Installation

Clone this repository and run the automated installer:

```sh
git clone https://github.com/mosyans/spotify-freebsd.git
cd spotify-freebsd
chmod +x install.sh
./install.sh
```

---

## What the Installer Does

1. **Linuxulator Verification**: Ensures `linux` and `linux64` kernel modules are loaded and configured in `/etc/rc.conf`.
2. **Dependency Resolution**: Installs `linux_base-rl9` and unpacks required glibc compatibility libraries (`libatomic`, `libcurl-gnutls`).
3. **Network Stack Optimization**: Sets `/compat/linux/etc/gai.conf` to prioritize IPv4 resolving, avoiding IPv6 connection timeouts inside the emulator.
4. **CEF Engine Patch**: Patches `xpui.spa` using `scripts/patch_xpui.py` to ensure `navigator.onLine` and `OfflineContext` remain active, resolving the infinite search spinner bug.
5. **System Integration**: Installs the binary launcher to `/usr/local/bin/spotify` and application shortcuts to `/usr/local/share/applications/`.

---

## Running

Launch Spotify from your preferred application launcher (Wofi, Rofi, dmenu, KDE, XFCE) or from the terminal:

```sh
spotify
```

---

## Uninstallation

To cleanly remove the client and its shortcuts:

```sh
cd spotify-freebsd
chmod +x uninstall.sh
./uninstall.sh
```

---

## License
MIT License. Spotify is a registered trademark of Spotify AB. This project is an independent community compatibility layer and is not affiliated with or endorsed by Spotify AB.
