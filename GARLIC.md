# Garlic SaveMgr — Complete Guide for PS5 Firmware 13.00 (`GARLIC.md`)

**Garlic SaveMgr** (`earthonion/garlic-savemgr`) is a local, USB, network, and cloud save manager for jailbroken PS5 consoles with backward compatibility for PS4 saves. Within the PS5 Firmware 13.00 release bundle (`AIO.zip` / `ps5-1300-usb-stage.zip`), it runs an embedded web server on **port `8082`** so you can inspect, decrypt, edit, resign, import, export, and automatically back up both PS5 and PS4 save files from a browser on a PC, phone, or tablet.

- **Upstream Repository:** [earthonion/garlic-savemgr](https://github.com/earthonion/garlic-savemgr)
- **Author / Credit:** `earthonion` & contributors
- **Staged Bundle Payload:** `garlic-savemgr.elf` (located at the USB root and in `ps5_autoloader/` when staged via `setup.bat` or `setup.sh`)
- **Default Web UI Address:** `http://<YOUR_PS5_IP>:8082` (or `http://127.0.0.1:8082` on-device)

> **FW 13.00 Safety & Network Note:** Keep Sony update domains and unwanted app update prompts blocked via your DNS configuration (`README.md` Section 1) before launching entry points or network utilities. Always verify a game's required firmware, backport/fakelib status, and `kstuff-ng` / `ShadowMountPlus` state before launching titles on FW 13.00.

## Table of Contents

1. [Bundle Position, Quick Start & Rest Mode Behavior](#1-bundle-position-quick-start--rest-mode-behavior)
2. [Understanding Save Formats, Resigning & Zero-Loss Safety](#2-understanding-save-formats-resigning--zero-loss-safety)
   - [A. Encrypted (`_enc`) vs. Decrypted (`_dec`) Saves](#a-encrypted-_enc-vs-decrypted-_dec-saves)
   - [B. Browse Tab — Inspecting, Editing & Bulk Exporting Live Saves](#b-browse-tab--inspecting-editing--bulk-exporting-live-saves)
   - [C. Encrypt Tab — Repacking & Resigning Saves to Your Profile](#c-encrypt-tab--repacking--resigning-saves-to-your-profile)
   - [D. Import Save Tab — Safely Writing Saves to the Console](#d-import-save-tab--safely-writing-saves-to-the-console)
3. [Multi-Destination Backups, Cloud Sync & Retention (`Settings` Tab)](#3-multi-destination-backups-cloud-sync--retention-settings-tab)
   - [A. Supported Backup Destinations](#a-supported-backup-destinations)
   - [B. Atomic Writes & Automatic Backup Pruning (`keep_last`)](#b-atomic-writes--automatic-backup-pruning-keep_last)
4. [Automating Backups on Game Close (`auto_backup`)](#4-automating-backups-on-game-close-auto_backup)
   - [A. How the Background Watcher Works](#a-how-the-background-watcher-works)
   - [B. Step-by-Step Automation Setup](#b-step-by-step-automation-setup)
   - [C. Reference `/data/garlic/cloud.json` Configuration](#c-reference-datagarliccloudjson-configuration)
5. [Troubleshooting & Recovery](#5-troubleshooting--recovery)
6. [Quick Reference Checklist](#6-quick-reference-checklist)

---

## 1. Bundle Position, Quick Start & Rest Mode Behavior

In the PS5 FW 13.00 bundle, `garlic-savemgr.elf` is staged automatically via `setup.bat` (Windows) or `setup.sh` (Linux / macOS) and listed in `ps5_autoloader/autoload.txt` in sequence:

1. `kstuff.elf` (`kstuff-ng`)
2. `OnionHEN.elf`
3. `shadowmountplus.elf`
4. `nanodns.elf`
5. `pldmgr.elf`
6. `webkit-autoloader-installer.elf`
7. `ps5upload.elf`
8. `dumpforge.elf`
9. `garlic-savemgr.elf`
10. `patch-bundle-loader-prospero.elf`
11. `neo-manager.elf`

### Getting Started & FW 13.00 Rules
1. **Trigger entry point & core payloads:** Boot your FW 13.00 entry point (such as **Y2JB** via YouTube `v01.000.030` on an offline-activated profile, or **WebKit Autoloader**) so an ELF loader is listening on **port `9021`**, with `kstuff.elf` and `OnionHEN.elf` loaded once per cold boot (avoiding duplicate `kstuff` instances or conflicting toolboxes/plugins).
2. **Check your PS5 IP:** Note your local IP under **Settings > Network > Connection Status > View Connection Status**.
3. **Start `garlic-savemgr.elf`:** It loads automatically if included in `ps5_autoloader/autoload.txt`, can be sent manually over **port `9021`**, or can be launched on demand by **Garlic Save Companion (`PPSA99137`)** if `127.0.0.1:8082` is not yet listening.
4. **Open the Web UI & Read the Save List:** Browse to `http://<YOUR_PS5_IP>:8082` on a device on your local network. Garlic SaveMgr reads `/system_data/priv/mms/app.db` at startup to group saves by **game title** (such as `ASTRO BOT`) with **PS5** (green), **PS4** (blue), and **BACKUP** (yellow) badges.
5. **Cold Boot vs. Rest Mode:** Depending on firmware and entry state, background ELF payloads and web UI servers (`port 8082`) may not persist cleanly across **Rest Mode**. After waking from Rest Mode, check `http://<YOUR_PS5_IP>:8082` and reload `garlic-savemgr.elf` over port `9021` if needed.

---

## 2. Understanding Save Formats, Resigning & Zero-Loss Safety

### A. Encrypted (`_enc`) vs. Decrypted (`_dec`) Saves

- **Encrypted Save Exports (`_enc`):**
  - **PS5 Saves:** Exports the raw encrypted save image directly from the console.
  - **PS4 Saves:** Exports a ZIP archive containing both the encrypted `sdimg_...` save image and its `.bin` sealed key companion file when present.
  - **Best For:** Exact 1:1 console backups, fast restores to the same account/console, and automated USB, local, FTP, or cloud backups.
- **Decrypted Save Exports (`_dec`):**
  - Mounts the save container via `/dev/pfsmgr` (detecting PS4 `0x01` vs. PS5 `0x02` headers) and extracts readable save files alongside `param.sfo` / `param.json` metadata.
  - **Best For:** Inspecting or modifying inner save files, save modding, or migrating/resigning saves across profiles or regions.

> **Golden Rule Before Modifying Saves:** Always export an **Encrypted (`_enc`)** or **Decrypted (`_dec`)** backup of your current save *before* importing or overwriting files on the PS5.

### B. Browse Tab — Inspecting, Editing & Bulk Exporting Live Saves

1. **Expand a Game Group:** Click any title folder in the save list to view its save slots.
2. **Mount & Inspect Files:** Select a save entry to mount it and browse its files and folders.
3. **Edit Save Contents:**
   - **Drag and Drop:** Drag files onto the **Browse** tab or onto a specific folder row to add or replace files at that path.
   - **Context / Mobile Menu:** Right-click a file (or open the mobile menu) to **Download**, **Upload File**, or **Delete**; right-click empty directory space to upload files into that folder.
4. **Bulk Title & Multi-Game Exports:**
   - Use the **3-dot menu** on a title group for **Export All** (decrypted or encrypted) or **Cloud Backup All** across all save slots for that title.
   - Check multiple games in the save list and use the **Bulk Bar** (**`Decrypted`**, **`Encrypted`**, or **`Cloud`**) to generate one ZIP per title in a single run.

### C. Encrypt Tab — Repacking & Resigning Saves to Your Profile

1. **Upload Decrypted Folder or ZIP:** Provide a decrypted save folder (via file picker or drag-and-drop) or decrypted ZIP archive. Garlic SaveMgr reads `param.sfo` fields (`TITLE_ID`, `SAVEDATA_DIRECTORY`, etc.) and builds a fresh PFS image (**PPR** format for PS4 saves, native **PFS** for PS5 saves).
2. **Configure Profile Resigning (`Account ID` & `User ID`):**
   - Updates both the **Account ID** (at offset `0x15C`) and **`user_id`** (`uint32_t` at offset `0x660` in `param.sfo`).
   - **Foreground User (Recommended Default):** Leave **User ID** blank to automatically target the PS5 profile currently signed in on the console.
   - **Specific Target Profile:** Enter a specific Account ID / User ID when preparing a save for another local profile.
3. **Download Repacked Output:** Download the encrypted, resigned save image named after your source folder.

### D. Import Save Tab — Safely Writing Saves to the Console

1. **Confirm Active Profile & Source:** Verify the target PS5 profile and choose your decrypted save folder or restorable/encrypted backup ZIP.
2. **Validate Metadata & Confirm Overwrites:** Review container structure and SFO metadata checks prior to writing.
3. **Close the Target Game First:** Completely exit the target game in the PS5 switcher before importing or overwriting saves—a running or suspended game can overwrite imported save data when closed or resumed.

---

## 3. Multi-Destination Backups, Cloud Sync & Retention (`Settings` Tab)

Garlic SaveMgr stages archives in `/data/garlic/tmp` and writes timestamped ZIP files using:

```text
<Target>/<TitleID>/<user|all>/<YYYYMMDD-HHMMSS>_<save>.zip
```

Each backup is written to a `.tmp` file first and atomically renamed to `.zip` upon completion so incomplete archives are not left behind during interruptions.

### A. Supported Backup Destinations

1. **Local PS5 Storage (`local`):** Writes backup ZIPs to the PS5 SSD (default path: `/data/garlic/backups`).
2. **USB Drive (`usb`):** Writes backup ZIPs to attached USB storage (default path: `/mnt/usb0/garlic-backups`).
3. **FTP Server (`ftp`):** Streams backup ZIPs over the network to a passive FTP server on your PC or NAS (supports host, port, credentials, remote path, and TLS option).
4. **Google Drive (`google_drive` in `browser` mode):** Queues backup ZIPs under `/data/garlic/cloud_queue/` on the PS5 and uploads queued items to Google Drive whenever you open the **Settings** tab in a browser on your PC or phone:
   - **Personal My Drive Folder:** Choose **Browser OAuth Token** in **Settings** and enter a Drive-scoped OAuth access token.
   - **Google Shared Drive / Workspace:** Supply **Service Account** JSON credentials and share the target Drive folder ID with the service account email.
   - Run **Test Drive Access** or **Test FTP** in **Settings** to verify access before relying on scheduled or automatic backups.

### B. Atomic Writes & Automatic Backup Pruning (`keep_last`)

In **Settings > Backup Destinations**, configure **`Keep last N backups per title`** (`backup_targets.keep_last`) for `local` and `usb` destinations:

- **`0` (Default):** Keeps all backup ZIPs without pruning.
- **`1` to `1000` (Recommended: `3` to `5`):** After writing a new backup ZIP to `local` or `usb`, retains the **N newest ZIPs** for that title/user/save series and removes older ones while logging deletions, keeping the newly written backup protected even if the system clock changes.

---

## 4. Automating Backups on Game Close (`auto_backup`)

### A. How the Background Watcher Works

When `auto_backup.enabled` is enabled, a background watcher thread on the PS5:

1. Tracks the active title via PS5 LNC symbols (with `mtime` polling fallback).
2. Snapshots watched save file sizes and modification timestamps when a game starts.
3. Waits **`settle_seconds`** (default `15` seconds) after the game closes so save writes finish flushing to disk.
4. Packages the updated save and sends it to all enabled destinations (`local`, `usb`, `ftp`, and/or the `google_drive` browser queue).

### B. Step-by-Step Automation Setup

1. Open **`http://<YOUR_PS5_IP>:8082`** and select the **Settings** tab (or edit `/data/garlic/cloud.json` directly via FTP or a file manager).
2. **Configure Watched Title IDs (`watch_titles`):**
   - List the Title IDs to monitor automatically (for example, `["PPSA01234", "CUSA12345"]`).
   - When `watch_titles` is non-empty, automatic watcher backups and manual cloud uploads apply to those titles; leave `watch_titles` empty (`[]`) to keep manual cloud actions unrestricted across all titles.
3. **Select Destinations & Retention:**
   - Enable **`usb`** (`/mnt/usb0/garlic-backups`), **`local`** (`/data/garlic/backups`), **`ftp`**, and/or **`google_drive`**.
   - Set **`keep_last`** (such as `3` to `5`) to keep recent checkpoints while preventing old backups from filling storage.
4. **Enable Auto Backup:**
   - Set `"enabled": true` under `auto_backup` with `"poll_seconds": 5` and `"settle_seconds": 15` (keep `settle_seconds` at `15` or higher so compression and `.tmp` to `.zip` renames finish before powering down or unplugging USB), then save settings.

### C. Reference `/data/garlic/cloud.json` Configuration

```json
{
  "enabled": true,
  "provider": "usb",
  "watch_titles": ["PPSA01234", "CUSA12345"],
  "ftp": {
    "host": "192.168.1.100",
    "port": 21,
    "user": "ps5_saves",
    "pass": "password",
    "remote_path": "/ps5-saves/",
    "use_tls": false
  },
  "auto_backup": {
    "enabled": true,
    "poll_seconds": 5,
    "settle_seconds": 15,
    "queue_for_browser_drive": true
  },
  "backup_targets": {
    "keep_last": 5,
    "local": {
      "enabled": true,
      "path": "/data/garlic/backups"
    },
    "usb": {
      "enabled": true,
      "path": "/mnt/usb0/garlic-backups"
    },
    "ftp": {
      "enabled": false
    },
    "google_drive": {
      "enabled": false
    }
  }
}
```

---

## 5. Troubleshooting & Recovery

- **Cannot Reach `http://<YOUR_PS5_IP>:8082`:**
  - Confirm `garlic-savemgr.elf` is running on the PS5 and your client device is on the same local network as the PS5's current IP address.
- **Web UI Stops Responding After Rest Mode:**
  - Background ELF payloads may not persist cleanly across Rest Mode depending on firmware and entry state—re-send `garlic-savemgr.elf` over port `9021` (or re-run your autoloader/payload launcher) after waking the console.
- **Google Drive Queued Backups Not Appearing:**
  - Open the **Settings** tab in a browser on your PC or phone to flush queued items from `/data/garlic/cloud_queue/`, and verify OAuth token or Service Account folder sharing with **Test Drive Access**.
- **Save Overwritten After Importing:**
  - Confirm the target game was completely closed (not suspended) before importing, and restore from your pre-import `_enc` / `_dec` backup or timestamped ZIP archive if needed.

---

## 6. Quick Reference Checklist

- [ ] `garlic-savemgr.elf` is staged via `setup.bat` / `setup.sh` and ordered properly in `ps5_autoloader/autoload.txt`.
- [ ] An encrypted (`_enc`) or decrypted (`_dec`) backup is exported before modifying, resigning, or importing saves, and the target game is fully closed before importing.
- [ ] `/data/garlic/cloud.json` has `settle_seconds` at `15` or higher and a sensible `keep_last` value (such as `3`–`5`) for `local` and `usb` (`/mnt/usb0/garlic-backups`) targets.
- [ ] `http://<YOUR_PS5_IP>:8082` is re-verified after waking from Rest Mode before starting save operations.
