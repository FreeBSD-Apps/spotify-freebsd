# Spotify Desktop for FreeBSD (Linuxulator / Rocky 9)

![Spotify Desktop running on FreeBSD Hyprland](assets/screenshot.jpg)

Automated installer and compatibility patcher to run the official **Spotify Desktop Client** on **FreeBSD 14 / 15 (`amd64`)** via the 64-bit Linuxulator (`linux_base-rl9`) — with full Search, Browse, and PulseAudio/PipeWire playback support!

> [!NOTE]
> **No Proprietary Client Binaries Included:** This repository contains **only** open-source installer scripts, XPUI compatibility patchers, and desktop integration templates. At install time, `install.sh` downloads the official upstream Linux `.deb` package and Rocky Linux 9 `libatomic` RPM to build a local Linuxulator installation on your machine.

---

## Architecture Overview

Running the official Linux Spotify Desktop (CEF/Chromium) inside FreeBSD's Linuxulator normally fails due to missing `glibc` libraries (`libatomic.so.1`, `libcurl-gnutls.so.4`), IPv6 DNS hangs, and missing Linux Netlink route-change events (which cause `navigator.onLine` to return `false` and trap Search/Home in an infinite loading spinner). This installer resolves every layer automatically:

```mermaid
flowchart TD
    USER["FreeBSD Host (/usr/local/bin/spotify)"] --> WRAPPER["Wrapper (bin/spotify)<br/>PulseAudio Socket/Cookie + Software GL"]
    WRAPPER --> LINUX["FreeBSD 64-bit Linuxulator (/compat/linux, Rocky 9)"]
    LINUX --> LIBS["glibc Bridge<br/>libatomic.so.1 + libcurl-gnutls.so.4 + gai.conf (IPv4)"]
    LINUX --> SPOTIFY["Official Spotify Desktop 1.2.18 (CEF)"]
    SPOTIFY --> XPUI["Patched xpui.spa (scripts/patch_xpui.py)<br/>navigator.onLine + OfflineContext + OfflineStatusProvider"]
    SPOTIFY <-->|"unix:/var/run/xdg/$USER/pulse/native"| AUDIO["FreeBSD PulseAudio / PipeWire"]
```

### Key Technical Highlights
- **Official Desktop Client (`1.2.18.999`):** Full official Spotify Desktop experience, not a web wrapper.
- **Netlink `navigator.onLine` & Infinite Search Fix (`scripts/patch_xpui.py`):** Patches `xpui.spa` (`index.html` and `xpui.js` modules `7442` `OfflineContext` and `47237` `OfflineStatusProvider`) so Search and Home views never freeze in Linuxulator's offline detection trap.
- **Linuxulator GLIBC & Library Bridge:** Automatically enables `linux`/`linux64` kernel modules, installs `linux_base-rl9`, symlinks `libcurl-gnutls.so.4 -> libcurl.so.4`, and installs Rocky Linux 9's `libatomic.so.1` into `/compat/linux/usr/lib64/`.
- **IPv4 DNS Priority (`/compat/linux/etc/gai.conf`):** Configures `precedence ::ffff:0:0/96 100` to prevent CEF API/CDN timeouts inside the Linuxulator network stack.
- **PulseAudio / PipeWire & GPU Stability (`bin/spotify`):** Auto-exports `PULSE_SERVER` and `PULSE_COOKIE` for seamless audio playback, and applies software rasterizer fallbacks (`LIBGL_ALWAYS_SOFTWARE=1`, `LIBGL_DRI3_DISABLE=1`, `--disable-gpu`) for stable rendering across integrated and dedicated GPUs.
- **Desktop Integration:** Installs `/usr/local/bin/spotify`, `~/.local/bin/spotify`, `spotify.desktop`, and `hicolor` application icons (`16x16` through `512x512`).

---

## Requirements

- **OS:** FreeBSD 14.x or 15.x (`amd64`)
- **Privileges:** Root or `sudo` access (for `pkg install`, `sysrc`, `kldload`, and `/compat/linux` setup)
- **Audio:** PulseAudio or PipeWire (`pipewire-pulse`) running on the FreeBSD host

---

## Quick Installation

```sh
git clone https://github.com/FreeBSD-Apps/spotify-freebsd.git
cd spotify-freebsd
chmod +x install.sh uninstall.sh
./install.sh
```

---

## What the Installer Does

1. **Linuxulator Verification:** Enables `linux_enable="YES"` via `sysrc` and loads `linux` and `linux64` kernel modules.
2. **Host Dependencies:** Installs `linux_base-rl9`, `rpm2cpio`, `curl`, `python3`, and `ca_root_nss` via `pkg`.
3. **Network & DNS Optimization:** Sets IPv4 precedence in `/compat/linux/etc/gai.conf` and ensures `/compat/linux/etc/resolv.conf` is populated.
4. **Linux Shared Libraries:** Creates `libcurl-gnutls.so.4 -> libcurl.so.4` and extracts `libatomic.so.1` from Rocky Linux 9 BaseOS.
5. **Spotify Client Extraction:** Downloads and extracts `spotify-client_1.2.18.999.g9b38fc27_amd64.deb` into `/compat/linux/`.
6. **XPUI Compatibility Patch:** Runs `scripts/patch_xpui.py` on `/compat/linux/usr/share/spotify/Apps/xpui.spa` (creating an automatic `.bak` backup).
7. **System & User Integration:** Installs the `spotify` launcher, `.desktop` entry, and icons.

---

## Usage

Launch Spotify from your Wayland/X11 application launcher (Wofi, Rofi, dmenu, KDE, GNOME, XFCE) or from the terminal:

```sh
spotify
```

---

## Uninstallation

```sh
cd spotify-freebsd
./uninstall.sh
```

User cache and configuration files remain in `~/.config/spotify` and `~/.cache/spotify` unless removed manually.

---

## Legal Disclaimer & License

- **Scripts License:** MIT License (see [LICENSE](LICENSE)) — applies **solely** to the installer scripts, compatibility patchers, and desktop templates in this repository.
- **No Affiliation:** This is an independent, unofficial community compatibility project for FreeBSD and is **not** affiliated with, endorsed by, or supported by Spotify AB.
- **Third-Party Software:** Spotify is a registered trademark of Spotify AB, and the official Spotify Desktop client is proprietary software. By running `install.sh`, you download the upstream package at installation time subject to Spotify's Terms and Conditions of Use. Use local interoperability patches at your own risk.
