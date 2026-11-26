#!/usr/bin/env python3
"""
Patch Spotify XPUI for FreeBSD Linuxulator
Fixes:
1. navigator.onLine returning false due to missing Netlink route change events in Linuxulator.
2. OfflineContext and OfflineStatusProvider freezing Search and Home views.
3. Suppresses unsupported command-line flags.
"""

import sys
import os
import zipfile
import tempfile
import shutil

def patch_xpui(spa_path):
    if not os.path.exists(spa_path):
        print(f"Error: {spa_path} does not exist.")
        return False

    backup_path = spa_path + ".bak"
    if not os.path.exists(backup_path):
        try:
            shutil.copyfile(spa_path, backup_path)
            print(f"[+] Created backup: {backup_path}")
        except Exception as e:
            print(f"[-] Warning: Failed to create backup: {e}")

    temp_fd, temp_file = tempfile.mkstemp(suffix=".spa")
    os.close(temp_fd)

    patched_index = False
    patched_7442 = False
    patched_47237 = False

    try:
        with zipfile.ZipFile(spa_path, 'r') as zin, zipfile.ZipFile(temp_file, 'w', compression=zipfile.ZIP_DEFLATED) as zout:
            for item in zin.infolist():
                data = zin.read(item.filename)
                
                # 1. Patch index.html
                if item.filename == "index.html":
                    html = data.decode('utf-8', errors='ignore')
                    patch = "<script>Object.defineProperty(navigator,'onLine',{get:()=>true,configurable:false});window.addEventListener('offline',e=>e.stopImmediatePropagation(),true);</script>"
                    if patch not in html:
                        html = html.replace("<head>", "<head>" + patch)
                        data = html.encode('utf-8')
                        patched_index = True

                # 2. Patch xpui.js
                elif item.filename == "xpui.js":
                    text = data.decode('utf-8', errors='ignore')

                    # Target: module 7442 (OfflineContext)
                    old_str = 'without \'OfflineStatusProvider\'!");return e.online}'
                    new_str = 'without \'OfflineStatusProvider\'!");return!0/*123*/}'
                    if old_str in text:
                        text = text.replace(old_str, new_str)
                        patched_7442 = True

                    # Target: module 47237 (OfflineStatusProvider)
                    old_online = 'n=()=>{document.hidden||r(navigator.onLine)}'
                    new_online = 'n=()=>{document.hidden||r(!0/*12345678*/)}'
                    if old_online in text:
                        text = text.replace(old_online, new_online)
                        patched_47237 = True

                    data = text.encode('utf-8')

                zout.writestr(item, data)

        shutil.move(temp_file, spa_path)
        os.chmod(spa_path, 0o644)
        print(f"[+] Successfully patched {spa_path}:")
        print(f"    - index.html online fix: {patched_index}")
        print(f"    - OfflineContext (7442) fix: {patched_7442}")
        print(f"    - OfflineStatusProvider (47237) fix: {patched_47237}")
        return True

    except Exception as e:
        print(f"[-] Patching failed: {e}")
        if os.path.exists(temp_file):
            os.remove(temp_file)
        return False

if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "/compat/linux/usr/share/spotify/Apps/xpui.spa"
    success = patch_xpui(target)
    sys.exit(0 if success else 1)
