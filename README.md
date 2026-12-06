# PS5 Firmware 13.00 Jailbreak & FPKG Guide

Simple all-in-one guide for setting up the PS5 firmware 13.00 bundle (`AIO.zip`), configuring DNS and update blocks first, activating your account for Y2JB, triggering an entry point, loading payloads, staging files with `setup.bat`, and managing games, saves, and homebrew.

## Table of Contents

- [1\. Configure DNS & Disable Auto-Updates First (Before Any Entry Point)](#1-configure-dns--disable-auto-updates-first-before-any-entry-point)  
- [2\. Prepare the USB Drive (`AIO.zip` & `setup.bat`)](#2-prepare-the-usb-drive-aiozip--setupbat)  
- [3\. Activate Your Account Offline (Required for Y2JB)](#3-activate-your-account-offline-required-for-y2jb)  
- [4\. Trigger Entry Point & Load Payloads (FW 13.00)](#4-trigger-entry-point--load-payloads-fw-1300)  
- [5\. How to Use Dump Forge](#5-how-to-use-dump-forge)  
- [6\. How to Use Garlic SaveMgr](#6-how-to-use-garlic-savemgr)  
- [7\. How to Use PS Patch System & NeoEnabler](#7-how-to-use-ps-patch-system--neoenabler)  
- [8\. Install & Run Homebrew / FPKGs](#8-install--run-homebrew--fpkgs)  
- [9\. Ports, Paths & Companion Guides](#9-ports-paths--companion-guides)  
- [10\. Upstream Sources & Credits](#10-upstream-sources--credits)

## 1\. Configure DNS & Disable Auto-Updates First (Before Any Entry Point)

Do this **before** connecting to the internet or opening any entry point so your PS5 stays safely on firmware 13.00 and blocks Sony update servers and YouTube app update prompts.

1. **Turn off automatic system updates:**  
- Go to **Settings \-\> System \-\> System Software \-\> System Software Update and Settings** and turn **OFF** both **Download Update Files Automatically** and **Install Update Files Automatically**.  
2. **Set Manual DNS on your PS5 network connection:**  
     
- Go to **Settings \-\> Network \-\> Settings \-\> Set Up Internet Connection**, press **Options** on your Wi-Fi or LAN connection, select **Advanced Settings**, and set **DNS Settings** to **Manual**.  
    
- Choose one of the three setups below:  
    
- **Option A — Easiest Plug-and-Play Update-Blocking DNS (Recommended for First-Time Setup):**  
    
  - **Primary DNS:** `62.210.38.117` *(Nomadic's update-blocking DNS)*  
  - **Secondary DNS:** `45.56.67.85` *(or `165.227.83.145`)*


- **Option B — Local PC Host DNS (When Self-Hosting `ps5-webkit-autoloader`):**  
    
  - **Primary DNS:** `<YOUR_PC_LOCAL_IP>` *(e.g., `192.168.1.50`)*  
  - **Secondary DNS:** `0.0.0.0`


- **Option C — On-Console Local DNS Blocker (`nanoDNS`, After Jailbreak Is Active):**  
    
  - Once `nanodns.elf` is running on the PS5, confirm `/data/nanodns/nanodns.ini` has `bind6=off` and blocks `youtube.com` and `*.youtube.com`, then switch PS5 **Primary DNS** to `127.0.0.1` and **Secondary DNS** to `0.0.0.0` so all DNS filtering runs locally on the console.

>   
> **Important Checks:**  
> 

> - When Sony servers are blocked by DNS, **Test Internet Connection** may report **Internet Connection: Failed**—this is normal and confirms update servers are blocked while local network tools (`PS5Upload`, `Dump Forge`, `Garlic SaveMgr`) continue working.  
> - If your PS5 was ever connected on **Automatic DNS** before setting Manual DNS, open **Notifications \-\> Downloads/Uploads** immediately and cancel/delete any queued system software update.  
> - Watch for IPv6 or router DNS leaks when using local DNS (`127.0.0.1` or a local host IP), and only switch PS5 Primary DNS to `127.0.0.1` once `nanodns.elf` is active on the console.

## 2\. Prepare the USB Drive (`AIO.zip` & `setup.bat`)

1. Download **`AIO.zip`** (or **`ps5-1300-usb-stage.zip`**) and **`SHA256SUMS.txt`** from the latest `bundle-YYYYMMDD` release.  
   - **`AIO.zip`** includes the USB staging layout plus `RELEASE_NOTES.md` and `SHA256SUMS.txt`.  
   - **`ps5-1300-usb-stage.zip`** contains the direct USB staging layout (`README_BUNDLE.txt`, `ps5_autoloader/`, `homebrew/PPSA99000/`, and staged payloads).  
2. Verify the checksum:

```sh
sha256sum -c SHA256SUMS.txt
```

3. Format a USB drive as **exFAT** (or **FAT32**), extract **`AIO.zip`** to the USB root, and plug it into your PS5.  
4. **Optional Windows Staging via `setup.bat`:**  
   - Double-click **`setup.bat`** to open the interactive **Unified Control Center** with one-key presets (**`P1`** for `USB Prep + Verify` on the first detected removable USB drive; **`P2`** for `Local Folder Stage` to `.\ps5_usb_stage`), live toggles (`Force`, `DryRun`, `SkipSHA`, `AutoFetch`), checksum verification, and `ps5_autoloader/autoload.txt` generation (`LF` line endings).  
   - Common CLI commands:

```
:: Verify an existing target folder or USB drive without modifying files
setup.bat -c -t .\ps5_usb_stage

:: Preview planned copies without writing changes
setup.bat -n -t E:\

:: Stage non-interactively from a local archive and overwrite existing files
setup.bat --no-prompt -f -a .\AIO.zip -t .\ps5_usb_stage
```

## 3\. Activate Your Account Offline (Required for Y2JB)

**Y2JB** requires your PS5 local user profile to be PSN-activated so the console will launch the YouTube app (`v01.000.030`) offline. If your account is not already activated, complete this step **before** setting up Y2JB:

1. **Trigger an initial exploit & load `kstuff`:** Use **WebKit Autoloader** (or another available entry point) to gain ELF loader access (`port 9021`), then load `kstuff.elf` (`kstuff-ng`).  
2. **Offline-activate your profile:**  
- **Via `OnionHEN Toolbox`:** Load `OnionHEN.elf` (after `kstuff.elf`), open **Settings \-\> OnionHEN Toolbox**, and run **Offline Account Activator** for your active user profile.  
- **Or via standalone activator payload (`ps5-offline-account-activator`):** Send the offline account activator `.elf` to your PS5 on `port 9021`, enter a valid 16-character hex Account ID (for example `1111111111111111`), and restart/re-log into your profile so the activation takes effect.  
3. **Stage Y2JB (`download0.dat`):** Once your profile is activated, place `download0.dat` (and run `ps5-y2jb-installer` if installing from USB/network) so YouTube `v01.000.030` boots directly into the Y2JB autoloader.

## 4\. Trigger Entry Point & Load Payloads (FW 13.00)

1. **Trigger your entry point:** Launch your configured entry method—such as **Y2JB** (launching YouTube `v01.000.030` on an activated profile for FW 12.60–13.20) or **WebKit Autoloader** (`webkit-autoloader-installer.elf`).  
2. **Load `kstuff` before `OnionHEN`:** Load `kstuff.elf` (`kstuff-ng`) first, then load `OnionHEN.elf` once per cold boot (`OnionHEN` requires `kstuff` to already be loaded and should not run alongside conflicting toolboxes or duplicate `kstuff` instances).  
3. **Follow `autoload.txt` order & Rest Mode rules:**  
   - Keep `ps5_autoloader/autoload.txt` ordered with `kstuff.elf` and `OnionHEN.elf` first, followed by supporting payloads in sequence:  
     - `shadowmountplus.elf`  
     - `nanodns.elf`  
     - `pldmgr.elf`  
     - `webkit-autoloader-installer.elf`  
     - `ps5upload.elf`  
     - `dumpforge.elf`  
     - `garlic-savemgr.elf`  
     - `patch-bundle-loader-prospero.elf` *(PS Patch System — MUST load before `neo-manager.elf`)*  
     - `neo-manager.elf` *(NeoEnabler)*  
   - Keep `shadowmount` plugin files under `/data/OnionHEN/plugins/` and `/data/shadowmount/config.ini` restricted to homebrew paths, and avoid stacking conflicting patches or duplicate payload copies.  
   - Because background payloads/daemons may not persist across **Rest Mode** depending on your firmware/entry setup, verify active ports/services after waking from Rest Mode and re-load needed payloads if required.

>   
> **Before You Launch or Install:** Check each game's required firmware and `fakelib/` backport status before installing or launching on FW 13.00, and verify that any backports, `.pkg` files, or mounted images match your active `kstuff-ng` and `ShadowMountPlus` setup.

## 5\. How to Use Dump Forge

**Dump Forge** (`quer3q/ps5-dump-forge`) lets you inspect, convert, edit, pack, and install PS5 game dumps and packages right on the PS5 or from a browser/desktop client. *(See `DUMP.md` for the full step-by-step guide.)*

1. **Load the payload:** With your jailbreak and ELF loader (`port 9021`) running, load `dumpforge.elf` from the USB root / `ps5_autoloader/` or send it over port `9021` (or list it in `autoload.txt`).  
2. **Open the web UI:** Launch Dump Forge from its PS5 icon or open `http://<PS5_IP>:8095` in a browser on your PS5 or local network (use **L2 / R2** in the console browser to switch tabs).  
3. **Inspect & convert dumps:** Use **Storage** (Library and File Explorer) and **Convert** to inspect game metadata (`param.json`, required/backport firmware, embedded DLC) and convert between folders, images (`.exfat`, `.ffpkg`, `.ffpfs`, `.ffpfsc`), and packages without leaving temporary copies behind.  
4. **Compress assets or install `.pkg` files:** Use **Pack** for `zstd` or `LZ4` asset compression, and use the PS5 **Package installer** view (or **Connect** from a computer) to install `.pkg` / FPKG files over storage or the network.

## 6\. How to Use Garlic SaveMgr

**Garlic SaveMgr** (`earthonion/garlic-savemgr`) lets you back up, restore, resign, and automate decrypted or encrypted PS5 and PS4 save data directly on the console or from a browser. *(See `GARLIC.md` for the full step-by-step guide.)*

1. **Load the payload:** Send `garlic-savemgr.elf` to your PS5 over port `9021` (or include it in `ps5_autoloader/autoload.txt`).  
2. **Open the interface:** Open `http://<PS5_IP>:8082` in any browser on your local network.  
3. **Back up, resign, & restore saves:** Select your user profile and game title, export encrypted (`_enc`) or decrypted (`_dec`) save backups to internal storage, USB (`/mnt/usb0/garlic-backups`), FTP, or Google Drive, and safely import or resign saves when the target game is closed.

## 7\. How to Use PS Patch System & NeoEnabler

**PS Patch System** (`illusionyy/ps-patch-system`) applies XML game patches (60 FPS, resolution, and engine tweaks) to PS4 and PS5 executables at launch, while **NeoEnabler** (`gasb07/NeoEnabler`) hooks into it to force PS4 Pro mode, 8 GiB memory mode, and CPU/GPU boosts for PS4 games that lacked native Pro support.

1. **Load in strict order after every cold boot:**  
   - First load **`patch-bundle-loader-prospero.elf`** (`ps-patch-system`), then load **`neo-manager.elf`** (`NeoEnabler`).  
   - *Important:* If `neo-manager.elf` loads before `patch-bundle-loader-prospero.elf`, the NeoEnabler panel will report `ps-patch-system not loaded`. If that happens, load `patch-bundle-loader-prospero.elf`, click **Quit** in the NeoEnabler panel, and re-send `neo-manager.elf`.  
2. **Manage XML patches via PS Patch System (`port 23900`):**  
   - Open `http://<PS5_IP>:23900` in any browser (or select the shortcut in the PS5 **Media** tab \-\> **Options** \-\> **Keep in Home**).  
   - Place custom XML patch files in `/data/user/patches/xml_orbis` (for PS4 games) and `/data/user/patches/xml_prospero` (for PS5 games), then toggle patches on or off before launching a game.  
   - *Troubleshooting:* If a patched game hangs or shuts down at the splash screen, delete cached files inside `/data/user/patch_backup` over FTP, restart the console, and reload the payload.  
3. **Enable PS4 Pro Mode, 4K Patches & Boosts via NeoEnabler (`port 8765`):**  
   - Open `http://<PS5_IP>:8765` in a browser (or open the **NeoEnabler** shortcut in the PS5 **Media** tab).  
   - In **Games**, select your installed PS4 title (internal or external USB storage) and tick the desired resolution/FPS patch (set PS5 video output to `2160p` when using 4K patches). NeoEnabler merges cleanly with existing `ps-patch-system` XMLs (keeping the last 5 backups in `/data/neo-enabler/xml-backup/`).  
   - **Automatic PS4 Pro & 8 GiB Memory Mode:** When a PS4 game launches, NeoEnabler automatically activates PS4 Pro mode and 8 GiB memory budget (supported experimentally on FW 13.00) only if a selected patch requires them, restoring the default 5.25 GiB budget after the game closes.  
   - **Optional CPU / GPU Boost & 120 Hz Output:** Use the clock and **Advanced** tabs to enable PS4 CPU boost (3.2–3.5 GHz vs. 2.84 GHz stock), GPU clock targets (up to `2200 MHz` on standard PS5 or `2350 MHz` on PS5 Pro), or `120 Hz` output.

## 8\. Install & Run Homebrew / FPKGs

1. **Transfer & install via `PS5Upload`:** With your jailbreak and ELF loader (`port 9021`) active, load `ps5upload.elf` or connect from the `PS5Upload` app/web client using your PS5 IP to send and stream-install `.pkg` / FPKG files, homebrew, and game folders. *(See `UPLOAD.md` for the full step-by-step guide.)*  
2. **Install via `OnionHEN Toolbox` or `Dump Forge`:** Open **OnionHEN Toolbox \-\> File Browser** (or **Dump Forge**) to install `.pkg` / FPKG files with `kstuff-ng` active, and use the toolbox for system options like fan control.  
3. **Launch homebrew:** Open **ProsperoStore (`PPSA99000`)** from `homebrew/PPSA99000` on the home screen to browse and run homebrew apps.

## 9\. Ports, Paths & Companion Guides

| Service / Component | Port / Path | Notes & Companion Guide |
| :---- | :---- | :---- |
| ELF Loader | `port 9021` | Sends `.elf` payloads to the PS5 |
| Dump Forge Web UI | `http://<PS5_IP>:8095` | See `DUMP.md` (`L2 / R2` in PS5 browser) |
| Garlic SaveMgr Web UI | `http://<PS5_IP>:8082` | See `GARLIC.md` (USB backups: `/mnt/usb0/garlic-backups`) |
| PS5Upload Engine & Minion | `port 9120` (AVA1) / `http://127.0.0.1:9180` (Minion) | See `UPLOAD.md` (Docker Web UI: `port 19113`) |
| PS Patch System Web UI | `http://<PS5_IP>:23900` | XMLs in `/data/user/patches/xml_orbis` & `xml_prospero` |
| NeoEnabler Web UI | `http://<PS5_IP>:8765` | Requires `ps-patch-system` loaded first; logs in `/data/neo-enabler/` |
| ShadowMountPlus & Plugins | `/data/shadowmount/config.ini`, `/data/OnionHEN/plugins/` | Keep paths clean and restricted to homebrew/image locations |

## 10\. Upstream Sources & Credits

- **OnionHEN:** [aydencharles/onionHEN](https://github.com/aydencharles/onionHEN) — `aydencharles`  
- **kstuff-ng:** [EchoStretch/kstuff-ng](https://github.com/EchoStretch/kstuff-ng) — `EchoStretch` (with `sleirsgoevy` & contributors)  
- **ShadowMountPlus:** [drakmor/shadowMountPlus](https://github.com/drakmor/shadowMountPlus) — `drakmor`  
- **ProsperoStore:** [darkxex/ProsperoStore](https://github.com/darkxex/ProsperoStore) — `darkxex`  
- **PS5 WebKit Autoloader:** [itsPLK/ps5-webkit-autoloader](https://github.com/itsPLK/ps5-webkit-autoloader) — `itsPLK`  
- **PS5 Y2JB Autoloader:** [itsPLK/ps5-y2jb-autoloader](https://github.com/itsPLK/ps5-y2jb-autoloader) — `itsPLK` (forked from `Gezine/Y2JB`)  
- **Y2JB Installer:** [jamesst20/ps5-y2jb-installer](https://github.com/jamesst20/ps5-y2jb-installer) — `jamesst20`  
- **PS5 Payload Manager:** [itsPLK/ps5-payload-manager](https://github.com/itsPLK/ps5-payload-manager) — `itsPLK`  
- **nanoDNS:** [drakmor/nanoDNS](https://github.com/drakmor/nanoDNS) — `drakmor`  
- **PS5Upload:** [phantomptr/ps5upload](https://github.com/phantomptr/ps5upload) — `phantomptr`  
- **Dump Forge:** [quer3q/ps5-dump-forge](https://github.com/quer3q/ps5-dump-forge) — `quer3q`  
- **Garlic SaveMgr:** [earthonion/garlic-savemgr](https://github.com/earthonion/garlic-savemgr) — `earthonion`  
- **PS Patch System:** [illusionyy/ps-patch-system](https://github.com/illusionyy/ps-patch-system) — `illusionyy`  
- **NeoEnabler:** [gasb07/NeoEnabler](https://github.com/gasb07/NeoEnabler) — `gasb07`
