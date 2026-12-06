# PS5 Firmware 13.00 Jailbreak & FPKG Guide

Simple all-in-one guide for setting up the PS5 firmware 13.00 bundle (`AIO.zip`), configuring DNS first, activating your account for Y2JB, triggering an entry point, loading payloads, and managing games, saves, and homebrew.

## 1. Configure DNS First (Before Any Entry Point)

Set your PS5 DNS before opening entry points or exploits so you stay on firmware 13.00 and block unwanted updates.

- **Initial entry / hosting setup:** In **Settings -> Network -> Settings -> Set Up Internet Connection -> Advanced Settings**, set **DNS Settings** to **Manual**. Use your host/PC IP as **Primary DNS** (with **Secondary DNS** set to `0.0.0.0`) when hosting `ps5-webkit-autoloader` locally, or use **Automatic** only temporarily while staging if needed.
- **Local blocking (`nanoDNS`):** Once `nanodns.elf` is active on the PS5, confirm `/data/nanodns/nanodns.ini` has `bind6=off` and blocks `youtube.com` and `*.youtube.com`, then set PS5 **Primary DNS** to `127.0.0.1` so local DNS blocking handles traffic on-console.

## 2. Prepare the USB Drive (`AIO.zip`)

1. Download **`AIO.zip`** (or **`ps5-1300-usb-stage.zip`**) and **`SHA256SUMS.txt`** from the latest `bundle-YYYYMMDD` release.
2. Verify the checksum:
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
3. Format a USB drive as **exFAT** (or **FAT32**), extract **`AIO.zip`** to the USB root, and plug it into your PS5.

## 3. Activate Your Account Offline (Required for Y2JB)

**Y2JB** requires your PS5 local user profile to be PSN-activated so the console will launch the YouTube app (`v01.000.030`) offline. If your account is not already activated, do this **before** setting up Y2JB:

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
