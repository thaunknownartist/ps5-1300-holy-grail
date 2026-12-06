# PS5 Firmware 13.00 Jailbreak & FPKG Guide

Simple all-in-one guide for setting up the PS5 firmware 13.00 bundle (`AIO.zip`), configuring DNS and update blocks first, activating your account for Y2JB, triggering an entry point, loading payloads, and managing games, saves, and homebrew.

## Table of Contents

- [1. Configure DNS & Disable Auto-Updates First (Before Any Entry Point)](#1-configure-dns--disable-auto-updates-first-before-any-entry-point)
- [2. Prepare the USB Drive (`AIO.zip` & `setup.bat`)](#2-prepare-the-usb-drive-aiozip--setupbat)
  - [2.1 Windows Quick Start & Unified Control Center (`setup.bat`)](#21-windows-quick-start--unified-control-center-setupbat)
  - [2.2 What `setup.bat` Stages & Verifies](#22-what-setupbat-stages--verifies)
  - [2.3 Command-Line & Verification Examples](#23-command-line--verification-examples)
  - [2.4 Troubleshooting Common Windows & `setup.bat` Issues](#24-troubleshooting-common-windows--setupbat-issues)
- [3. Activate Your Account Offline (Required for Y2JB)](#3-activate-your-account-offline-required-for-y2jb)
- [4. Trigger Entry Point & Load Payloads (FW 13.00)](#4-trigger-entry-point--load-payloads-fw-1300)
- [5. How to Use Dump Forge](#5-how-to-use-dump-forge)
- [6. How to Use Garlic SaveMgr](#6-how-to-use-garlic-savemgr)
- [7. Install & Run Homebrew / FPKGs](#7-install--run-homebrew--fpkgs)
- [8. Upstream Sources & Credits](#8-upstream-sources--credits)

## 1. Configure DNS & Disable Auto-Updates First (Before Any Entry Point)

Do this **before** connecting to the internet or opening any entry point so your PS5 stays safely on firmware 13.00 and blocks Sony update servers and YouTube app update prompts.

1. **Turn off automatic system updates:**
  - Go to **Settings -> System -> System Software -> System Software Update and Settings** and turn **OFF** both **Download Update Files Automatically** and **Install Update Files Automatically**.
2. **Set Manual DNS on your PS5 network connection:**
  - Go to **Settings -> Network -> Settings -> Set Up Internet Connection**, press **Options** on your Wi-Fi or LAN connection, select **Advanced Settings**, and set **DNS Settings** to **Manual**.
  - Choose one of the three setups below:

- **Option A — Easiest Plug-and-Play Update-Blocking DNS (Recommended for First-Time Setup):**
  - **Primary DNS:** `62.210.38.117` *(Nomadic's update-blocking DNS)*
  - **Secondary DNS:** `45.56.67.85` *(or `165.227.83.145`)*
- **Option B — Local PC Host DNS (When Self-Hosting `ps5-webkit-autoloader`):**
  - **Primary DNS:** `<YOUR_PC_LOCAL_IP>` *(e.g., `192.168.1.50`)*
  - **Secondary DNS:** `0.0.0.0`
- **Option C — On-Console Local DNS Blocker (`nanoDNS`, After Jailbreak Is Active):**
  - Once `nanodns.elf` is running on the PS5, confirm `/data/nanodns/nanodns.ini` has `bind6=off` and blocks `youtube.com` and `*.youtube.com`, then switch PS5 **Primary DNS** to `127.0.0.1` and **Secondary DNS** to `0.0.0.0` so all DNS filtering runs locally on the console.

> **Important Checks:**
> - When Sony servers are blocked by DNS, **Test Internet Connection** may report **Internet Connection: Failed**—this is normal and confirms update servers are blocked while local network tools (`PS5Upload`, `Dump Forge`, `Garlic SaveMgr`) continue working.
> - If your PS5 was ever connected on **Automatic DNS** before setting Manual DNS, open **Notifications -> Downloads/Uploads** immediately and cancel/delete any queued system software update.

## 2. Prepare the USB Drive (`AIO.zip` & `setup.bat`)

1. Download **`AIO.zip`** (or **`ps5-1300-usb-stage.zip`**) and **`SHA256SUMS.txt`** from the latest `bundle-YYYYMMDD` release.
2. Verify the checksum:
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
3. Format a USB drive as **exFAT** (or **FAT32**), extract **`AIO.zip`** to the USB root (or stage directly using `setup.bat` below), and plug it into your PS5.

### 2.1 Windows Quick Start & Unified Control Center (`setup.bat`)

`setup.bat` is a self-contained Windows batch script that delegates to an embedded PowerShell runner so you can stage and verify PS5 Firmware 13.00 payloads, autoloader files, and homebrew assets from a single unified interface or from the command line.

Double-click `setup.bat` (or run it with no arguments) to open the single-screen **Unified Control Center**:
* **Press `Enter`:** Runs staging and layout verification immediately using your current destination, `.zip` source, and option toggles.
* **One-Key Presets:**
  * **`P1` (`USB Prep + Verify`):** Selects the first detected removable USB drive, sets `Force=ON` and `RequireArchive=ON`, and runs immediately (or prompts if no removable USB drive is detected).
  * **`P2` (`Local Folder Stage`):** Targets `.\ps5_usb_stage` with `Force=ON` and runs immediately.
* **Destination & Bundle Selection:** Choose a listed drive or folder, enter a custom path, pick a detected local `.zip` bundle (`AIO.zip` or `ps5-1300-usb-stage.zip`), or browse for a local `.zip` file / URL.
* **Live Toggles:** Flip `Force`, `DryRun`, `SkipSHA`, or `AutoFetch` right on the main screen without leaving the menu.
* **Double-Click Error Pause:** When launched with no command-line arguments and an error occurs, the window pauses on exit so you can read the error message before it closes.

### 2.2 What `setup.bat` Stages & Verifies

* **SHA-256 Checksums:** Checks `SHA256SUMS.txt` (unless `SkipSHA` / `--no-sha` is enabled) and aborts on any hash mismatch before staging payloads.
* **Payload & Autoloader Layout:** Stages core/tool ELFs (`kstuff.elf`, `OnionHEN.elf`, `shadowmountplus.elf`, `nanodns.elf`, `pldmgr.elf`, `webkit-autoloader-installer.elf`, `ps5upload.elf`, `dumpforge.elf`, `garlic-savemgr.elf`), optional entry/homebrew files (`download0.dat`, `homebrew\PPSA99000`), and generates `ps5_autoloader\autoload.txt` in load order with Unix `LF` (`\n`) line endings.
* **Layout Check:** Prints `[OK]`, `[MISS]`, `[INFO]`, and `[WARN]` status lines plus a final ELF count summary.

### 2.3 Command-Line & Verification Examples

Run from `cmd.exe` or PowerShell when scripting or checking an existing folder/USB drive:

```bat
:: Verify an existing target folder or USB drive without modifying files
setup.bat -c -t .\ps5_usb_stage

:: Preview planned copies without writing changes
setup.bat -n -t E:\

:: Stage non-interactively from a specific local archive and overwrite existing files
setup.bat --no-prompt -f -a .\AIO.zip -t .\ps5_usb_stage
```

### 2.4 Troubleshooting Common Windows & `setup.bat` Issues

* **Missing or Invalid Archive:**
  * Place `AIO.zip` or `ps5-1300-usb-stage.zip` in the current working directory, `.\bundle_assets`, or `%USERPROFILE%\Downloads`, or select option `Browse / enter local .zip path or URL...` in the hub menu.
  * If you want to verify an existing target folder or USB drive without staging a new `.zip`, use `-c` / `--check-only` or leave `--require-archive` off.
* **SHA-256 Mismatch Error:**
  * A hash mismatch aborts staging before payloads are copied to the target directory or USB drive.
  * Re-download the `.zip` archive and its `SHA256SUMS.txt` file, or toggle `SkipSHA` / pass `--no-sha` if you are intentionally testing modified or custom payloads.
* **PowerShell Execution Policy or Script Launch Errors:**
  * `setup.bat` invokes PowerShell with `-NoProfile -ExecutionPolicy Bypass` and pauses on error when launched with no arguments so double-click users can read the output.
  * If `powershell.exe` or `pwsh.exe` is blocked by enterprise group policy or AppLocker, run `setup.bat` from an allowed terminal session or pre-stage the files manually and run `setup.bat -c -t <target>`.
* **Incomplete Layout or Missing `autoload.txt`:**
  * Run `setup.bat -c -t <target>` to inspect which ELFs (`[OK]` vs. `[MISS]`), `download0.dat`, `homebrew\PPSA99000`, and `ps5_autoloader\autoload.txt` are present, then re-run with `-f` / `--force` if files need to be refreshed.

## 3. Activate Your Account Offline (Required for Y2JB)

**Y2JB** requires your PS5 local user profile to be PSN-activated so the console will launch the YouTube app (`v01.000.030`) offline. If your account is not already activated, complete this step **before** setting up Y2JB:

1. **Trigger an initial exploit & load `kstuff`:** Use **WebKit Autoloader** (or another available entry point) to gain ELF loader access (`port 9021`), then load `kstuff.elf` (`kstuff-ng`).
2. **Offline-activate your profile:**
  - **Via `OnionHEN Toolbox`:** Load `OnionHEN.elf` (after `kstuff.elf`), open **Settings -> OnionHEN Toolbox**, and run **Offline Account Activator** for your active user profile.
  - **Or via standalone activator payload (`ps5-offline-account-activator`):** Send the offline account activator `.elf` to your PS5 on `port 9021`, enter a valid 16-character hex Account ID (for example `1111111111111111`), and restart/re-log into your profile so the activation takes effect.
3. **Stage Y2JB (`download0.dat`):** Once your profile is activated, place `download0.dat` (and run `ps5-y2jb-installer` if installing from USB/network) so YouTube `v01.000.030` boots directly into the Y2JB autoloader.

## 4. Trigger Entry Point & Load Payloads (FW 13.00)

1. **Trigger your entry point:** Launch your configured entry method—such as **Y2JB** (launching YouTube `v01.000.030` on an activated profile for FW 12.60–13.20) or **WebKit Autoloader** (`webkit-autoloader-installer.elf`).
2. **Load `kstuff` before `OnionHEN`:** Load `kstuff.elf` (`kstuff-ng`) first, then load `OnionHEN.elf` once per cold boot (`OnionHEN` requires `kstuff` to already be loaded and should not run alongside conflicting toolboxes).
3. **Load supporting payloads as needed:** Include `pldmgr.elf`, `ps5upload.elf`, `dumpforge.elf`, `garlic-savemgr.elf`, `shadowmountplus.elf`, and `nanodns.elf` according to your `ps5_autoloader/autoload.txt` order. Keep `shadowmount` plugin files under `/data/OnionHEN/plugins/` and `/data/shadowmount/config.ini` restricted to homebrew paths.

## 5. How to Use Dump Forge

**Dump Forge** (`quer3q/ps5-dump-forge`) lets you inspect, convert, edit, pack, and install PS5 game dumps and packages right on the PS5 or from a browser/desktop client. *(See `DUMP.md` for the full step-by-step guide.)*

1. **Load the payload:** With your jailbreak and ELF loader (`port 9021`) running, load `dumpforge.elf` from the USB root / `ps5_autoloader/` or send it over port `9021` (or list it in `autoload.txt`).
2. **Open the web UI:** Launch Dump Forge from its PS5 icon or open `http://<PS5_IP>:8095` in a browser on your PS5 or local network (use **L2 / R2** in the console browser to switch tabs).
3. **Inspect & convert dumps:** Use **Storage** (Library and File Explorer) and **Convert** to inspect game metadata (`param.json`, required/backport firmware, embedded DLC) and convert between folders, images (`.exfat`, `.ffpkg`, `.ffpfs`, `.ffpfsc`), and packages without leaving temporary copies behind.
4. **Compress assets or install `.pkg` files:** Use **Pack** for `zstd` or `LZ4` asset compression, and use the PS5 **Package installer** view (or **Connect** from a computer) to install `.pkg` / FPKG files over storage or the network.

## 6. How to Use Garlic SaveMgr

**Garlic SaveMgr** (`earthonion/garlic-savemgr`) lets you back up, restore, resign, and automate decrypted or encrypted PS5 and PS4 save data directly on the console or from a browser. *(See `GARLIC.md` for the full step-by-step guide.)*

1. **Load the payload:** Send `garlic-savemgr.elf` to your PS5 over port `9021` (or include it in `ps5_autoloader/autoload.txt`).
2. **Open the interface:** Open `http://<PS5_IP>:8082` in any browser on your local network.
3. **Back up, resign, & restore saves:** Select your user profile and game title, export encrypted (`_enc`) or decrypted (`_dec`) save backups to internal storage, USB (`/mnt/usb0/garlic-backups`), FTP, or Google Drive, and safely import or resign saves when the target game is closed.

## 7. Install & Run Homebrew / FPKGs

1. **Transfer & install via `PS5Upload`:** With your jailbreak and ELF loader (`port 9021`) active, load `ps5upload.elf` or connect from the `PS5Upload` app/web client using your PS5 IP to send and stream-install `.pkg` / FPKG files, homebrew, and game folders. *(See `UPLOAD.md` for the full step-by-step guide.)*
2. **Install via `OnionHEN Toolbox` or `Dump Forge`:** Open **OnionHEN Toolbox -> File Browser** (or **Dump Forge**) to install `.pkg` / FPKG files with `kstuff-ng` active, and use the toolbox for system options like fan control.
3. **Launch homebrew:** Open **ProsperoStore (`PPSA99000`)** from `homebrew/PPSA99000` on the home screen to browse and run homebrew apps.

## 8. Upstream Sources & Credits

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
