# Garlic SaveMgr — Complete All-in-One User Guide

**Garlic SaveMgr** (`earthonion/garlic-savemgr`) is a local, USB, network, and cloud save manager for jailbroken PS5 consoles with full backward compatibility for PS4 saves. It runs a lightweight embedded web server on your PS5 (`port 8082`) so you can inspect, decrypt, edit, resign, import, export, and automatically back up both PS5 and PS4 save files from a PC, phone, tablet, or browser—without risking save corruption or data loss.

* **Upstream Repository:** [earthonion/garlic-savemgr](https://github.com/earthonion/garlic-savemgr)
* **Author / Credit:** `earthonion` & contributors
* **Included Bundle Payload:** `garlic-savemgr.elf` (located at the USB root and in `ps5_autoloader/` when staged by the bundle)
* **Default Web UI Address:** `http://<YOUR_PS5_IP>:8082` (or `127.0.0.1:8082` on-device)

---

## Table of Contents

1. [Quick Start & Launching Garlic SaveMgr](#1-quick-start--launching-garlic-savemgr)
2. [Understanding Save Formats, Resigning & Zero-Loss Safety](#2-understanding-save-formats-resigning--zero-loss-safety)
   * [A. Encrypted (`_enc`) vs. Decrypted (`_dec`) Saves](#a-encrypted-_enc-vs-decrypted-_dec-saves)
   * [B. Browse Tab — Inspecting, Editing & Bulk Exporting Live Saves](#b-browse-tab--inspecting-editing--bulk-exporting-live-saves)
   * [C. Encrypt Tab — Repacking & Resigning Saves to Your Profile](#c-encrypt-tab--repacking--resigning-saves-to-your-profile)
   * [D. Import Save Tab — Safely Writing Saves to the Console](#d-import-save-tab--safely-writing-saves-to-the-console)
3. [Multi-Destination Backups, Cloud Sync & Retention (`Settings` Tab)](#3-multi-destination-backups-cloud-sync--retention-settings-tab)
   * [A. Supported Backup Destinations](#a-supported-backup-destinations)
   * [B. Atomic Writes & Automatic Backup Pruning (`keep_last`)](#b-atomic-writes--automatic-backup-pruning-keep_last)
4. [Automating Backups on Game Close (`auto_backup`)](#4-automating-backups-on-game-close-auto_backup)
   * [A. How the Background Watcher Works](#a-how-the-background-watcher-works)
   * [B. Step-by-Step Automation Setup](#b-step-by-step-automation-setup)
   * [C. Reference `/data/garlic/cloud.json` Configuration](#c-reference-datagarliccloudjson-configuration)
5. [Optimizing Garlic SaveMgr for PS5 FW 13.00 Homebrew](#5-optimizing-garlic-savemgr-for-ps5-fw-1300-homebrew)
6. [Troubleshooting & Recovery](#6-troubleshooting--recovery)

---

## 1. Quick Start & Launching Garlic SaveMgr

1. **Ensure prerequisites are active on your PS5:**
   * Trigger your firmware 13.00 jailbreak entry point (such as **Y2JB** on an activated profile or **WebKit Autoloader**) so an ELF loader is listening on **port `9021`** (with kernel/payload support such as `kstuff.elf` / `OnionHEN.elf` as needed for your setup).
   * Check and note your PS5's local IP address under **Settings -> Network -> Connection Status -> View Connection Status**.
2. **Load `garlic-savemgr.elf`:**
   * **Automatic at Boot/Jailbreak:** Add `garlic-savemgr.elf` to `ps5_autoloader/autoload.txt` on your USB drive so it starts automatically during autoloader execution.
   * **Manual Payload Send:** Send `garlic-savemgr.elf` to your PS5 over **port `9021`** using your ELF loader or payload manager.
   * **Optional Controller Companion (`PPSA99137`):** If you use **Garlic Save Companion**, it checks whether Garlic SaveMgr is already listening on `127.0.0.1:8082` and launches `garlic-savemgr.elf` if needed.
3. **Open the Web UI:**
   * From any PC, phone, or tablet on the same local network, open a browser and navigate to:
     ```text
     http://<YOUR_PS5_IP>:8082
     ```
4. **Read the Organized Save List:**
   * At startup, Garlic SaveMgr reads `/system_data/priv/mms/app.db` so saves appear under **actual game titles** (for example, `ASTRO BOT`) in collapsible folders rather than raw Title IDs alone.
   * Color-coded badges distinguish **PS5** (green), **PS4** (blue), and **BACKUP** (yellow) entries at a glance.

---

## 2. Understanding Save Formats, Resigning & Zero-Loss Safety

### A. Encrypted (`_enc`) vs. Decrypted (`_dec`) Saves

Choosing the right export/import format prevents accidental lockouts or lost companion data:

* **Encrypted Save Exports (`_enc`):**
  * **PS5 Saves:** Export the raw encrypted save image directly from the console.
  * **PS4 Saves:** Export a ZIP archive containing both the encrypted `sdimg_...` save image **and** its `.bin` sealed key companion file when present.
  * **Best For:** Exact 1:1 console backups, fast restores to the same account/console, and automated scheduled/USB/FTP/cloud backups.
* **Decrypted Save Exports (`_dec`):**
  * Mounts the save container via `/dev/pfsmgr` (automatically identifying PS4 `0x01` vs. PS5 `0x02` image headers) and extracts readable inner save files along with `param.sfo` / `param.json` metadata.
  * **Best For:** Inspecting or editing inner save files, save modding, or migrating/resigning save progress across profiles or regions.

> **Golden Rule Before Modifying Saves:** Always export an **Encrypted (`_enc`)** or **Decrypted (`_dec`)** backup of your current save *before* importing or overwriting files on the PS5.

### B. Browse Tab — Inspecting, Editing & Bulk Exporting Live Saves

Use the **Browse** tab to inspect and modify files inside mounted PS5 or PS4 save slots or export saves individually or in batches:

1. **Expand a Game Group:** Click any game title folder in the save list to reveal its individual save slots.
2. **Mount & Inspect Files:** Select a save entry to mount it and view its internal files and directories.
3. **Edit Save Contents:**
   * **Drag and Drop:** Drag files directly into the **Browse** tab—or drop them onto a specific folder row—to add or replace files inside that path.
   * **Context / Mobile Menu:** Right-click a file (or open the mobile options menu) to **Download**, **Upload File**, or **Delete**; right-click empty space in a directory to upload new files into that folder.
4. **Bulk Title & Multi-Game Exports:**
   * Open the **3-dot menu** on any title group to **Export All** (decrypted or encrypted) or run **Cloud Backup All** across every save slot under that title.
   * Select checkboxes on multiple games in the save list and use the **Bulk Bar** (**`Decrypted`**, **`Encrypted`**, or **`Cloud`**) to produce one clean ZIP per title in a single action.

### C. Encrypt Tab — Repacking & Resigning Saves to Your Profile

Use the **Encrypt** tab when you start from a decrypted save folder or decrypted ZIP archive (such as a community save or a save transferred from another profile/system) and need a properly formatted, resigned save image:

1. **Upload Decrypted Folder or ZIP:** Select a decrypted save folder (via file picker or drag-and-drop) or a decrypted ZIP archive. Garlic SaveMgr reads `param.sfo` geometry (`TITLE_ID`, `SAVEDATA_DIRECTORY`, etc.) and builds a fresh PFS image (**PPR** format for PS4 saves, native **PFS** for PS5 saves).
2. **Configure Profile Resigning (`Account ID` & `User ID`):**
   * Garlic SaveMgr updates both the **Account ID** (at offset `0x15C`) and **`user_id`** (`uint32_t` at offset `0x660` in `param.sfo`).
   * **Foreground User (Recommended Default):** Leave **User ID** blank so Garlic SaveMgr automatically targets the PS5 user profile currently signed in on your console.
   * **Specific Target Profile:** Supply a specific Account ID / User ID when preparing a save for a different local user profile.
3. **Download Repacked Output:** Download the generated encrypted, resigned save image (named after your source folder) so it is ready to import.

### D. Import Save Tab — Safely Writing Saves to the Console

Use the **Import Save** tab to restore backups or write decrypted/resigned save data back onto your PS5:

1. **Confirm Active Profile & Source:** Verify the target PS5 user profile and select your decrypted save folder or restorable/encrypted backup ZIP.
2. **Validate Metadata & Confirm Overwrites:** Garlic SaveMgr checks container structure and SFO metadata prior to writing and reports status clearly on completion.
3. **Close the Target Game First:** Always exit the target game completely from the PS5 switcher before importing or overwriting saves—if a game is running or suspended in the background, it can overwrite your imported save data when closed or resumed.

---

## 3. Multi-Destination Backups, Cloud Sync & Retention (`Settings` Tab)

Garlic SaveMgr packages backups into a staging directory (`/data/garlic/tmp`) and writes timestamped ZIP archives using the layout:

```text
<Target>/<TitleID>/<user|all>/<YYYYMMDD-HHMMSS>_<save>.zip
```

Each archive is written to a temporary `.tmp` file first and atomically renamed to `.zip` only after writing completes, preventing half-written or corrupt ZIPs if a transfer or power event occurs mid-write.

### A. Supported Backup Destinations

1. **Local PS5 Storage (`local`):** Writes backup ZIPs directly to the PS5 SSD (default path: `/data/garlic/backups`).
2. **USB Drive (`usb`):** Writes backup ZIPs directly to connected USB storage (default path: `/mnt/usb0/garlic-backups`).
3. **FTP Server (`ftp`):** Streams backup ZIPs directly from the PS5 over the network to a passive FTP server on your PC or NAS (supports host, port, credentials, remote path, and TLS flag).
4. **Google Drive (`google_drive` in `browser` mode):** Queues backup ZIPs under `/data/garlic/cloud_queue/` on the PS5 and uploads queued archives to Google Drive whenever you open the **Settings** tab in a browser on your PC or phone:
   * **Personal My Drive Folder:** Select **Browser OAuth Token** in **Settings** and enter a Drive-scoped OAuth access token.
   * **Google Shared Drive / Workspace:** Provide **Service Account** JSON credentials and share the target Drive folder ID with the service account email.
   * Use **Test Drive Access** or **Test FTP** in **Settings** to verify credentials and folder permissions before relying on automated backups.

### B. Atomic Writes & Automatic Backup Pruning (`keep_last`)

Control disk usage on `local` and `usb` targets with **`Keep last N backups per title`** (`backup_targets.keep_last`) in **Settings -> Backup Destinations**:

* **`0` (Default):** Retains every backup ZIP without automatic deletion.
* **`1` to `1000` (Recommended: `3` to `5`):** After a new backup ZIP is successfully written to `local` or `usb`, Garlic SaveMgr retains only the **N newest ZIPs** for that exact title/user/save series and removes older backups while logging each deletion. The newly written backup is protected even if the PS5 clock changes.

---

## 4. Automating Backups on Game Close (`auto_backup`)

### A. How the Background Watcher Works

When `auto_backup.enabled` is turned on, Garlic SaveMgr runs a background watcher thread on the PS5:

1. Tracks the currently running title using PS5 LNC symbols (with automatic `mtime` polling fallback).
2. Snapshots watched save file sizes and modification timestamps when a game starts.
3. Waits **`settle_seconds`** (default `15` seconds) after you close the game so the PS5 finishes flushing save writes to disk.
4. Packages the updated save and distributes it to every enabled destination (`local`, `usb`, `ftp`, and/or the `google_drive` browser queue).

### B. Step-by-Step Automation Setup

1. Open **`http://<YOUR_PS5_IP>:8082`** and select the **Settings** tab (or edit `/data/garlic/cloud.json` directly via FTP or a file manager).
2. **Configure Watched Title IDs (`watch_titles`):**
   * Add the Title IDs you want automatically monitored (for example, `["PPSA01234", "CUSA12345"]`).
   * When `watch_titles` is non-empty, automatic watcher backups and manual cloud uploads target those listed titles; leave `watch_titles` empty (`[]`) if you want manual cloud actions unrestricted across all titles.
3. **Select Destinations & Retention:**
   * Enable **`usb`** (`/mnt/usb0/garlic-backups`), **`local`** (`/data/garlic/backups`), **`ftp`**, and/or **`google_drive`**.
   * Set **`keep_last`** (for example `5`) to keep recent checkpoints without letting old archives accumulate indefinitely.
4. **Enable Auto Backup:**
   * Set `"enabled": true` under `auto_backup` with `"poll_seconds": 5` and `"settle_seconds": 15`, then save your settings.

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

## 5. Optimizing Garlic SaveMgr for PS5 FW 13.00 Homebrew

* **Autoload `garlic-savemgr.elf` on Every Jailbreak:** Include `garlic-savemgr.elf` in `ps5_autoloader/autoload.txt` so the background watcher and `port 8082` web server start automatically—helping protect recent save progress even if a kernel panic or reboot occurs.
* **Pair On-Console Storage with Off-Console Backups:** Enable `local` (`/data/garlic/backups`) alongside `usb` (`/mnt/usb0/garlic-backups`) or `ftp` so you have a fast local restore point plus a copy outside the console.
* **Use `keep_last: 3–5` to Balance Rollback Safety & Storage:** Keeping the last 3 to 5 saves per title lets you roll back bad edits or progression mistakes while keeping SSD and USB usage predictable.
* **Keep `settle_seconds` at `15` or Higher:** Allow at least `15` seconds after closing a game before powering off the PS5 or unplugging a USB drive so compression and atomic `.tmp` -> `.zip` renames complete cleanly.
* **Export Encrypted (`_enc`) Before Modding or Resigning:** Keep a clean encrypted backup before editing files in **Browse**, resigning in **Encrypt**, or restoring in **Import Save**.

---

## 6. Troubleshooting & Recovery

* **Cannot Reach `http://<YOUR_PS5_IP>:8082`:**
  * Verify `garlic-savemgr.elf` is running on the PS5 and that your client device is connected to the same local network as the PS5's current IP address.
* **Web UI Stops Responding After Rest Mode:**
  * Depending on your firmware/payload setup, background ELF payloads may not persist across Rest Mode—re-send `garlic-savemgr.elf` over port `9021` (or re-run your payload launcher) after waking the console.
* **Google Drive Queued Backups Not Appearing:**
  * Open the **Settings** tab in a browser on your PC or phone to flush queued items from `/data/garlic/cloud_queue/`, and verify your OAuth token or Service Account folder sharing with **Test Drive Access**.
* **Save Overwritten After Importing:**
  * Confirm the target game was completely closed (not suspended) before importing, and restore from your pre-import `_enc` / `_dec` backup or timestamped ZIP archive if needed.
