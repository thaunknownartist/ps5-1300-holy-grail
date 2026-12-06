# Garlic SaveMgr — Complete All-in-One User Guide

**Garlic SaveMgr** (`earthonion/garlic-savemgr`) is a local and cloud save manager for jailbroken PS5 consoles with full backward compatibility for PS4 saves. It runs a lightweight embedded web server on your PS5 (`port 8082`) so you can inspect, decrypt, edit, resign, import, export, and automatically back up both PS5 and PS4 save files from a PC, phone, or browser—without risking save corruption or data loss.

- **Upstream Repository:** [earthonion/garlic-savemgr](https://github.com/earthonion/garlic-savemgr)
- **Author / Credit:** `earthonion` & contributors
- **Included Bundle Payload:** `garlic-savemgr.elf` (located in the USB root and `ps5_autoloader/` when included in the release)

---

## 1. Quick Start & Launching Garlic SaveMgr

1. **Ensure prerequisites are active on your PS5:**
   - Trigger your firmware 13.00 jailbreak entry point so an ELF loader is listening on **port `9021`**.
   - Note your PS5's local IP address under **Settings -> Network -> View Connection Status**.
2. **Load `garlic-savemgr.elf`:**
   - **Automatic:** Add `garlic-savemgr.elf` to `ps5_autoloader/autoload.txt` on your USB drive.
   - **Manual:** Send `garlic-savemgr.elf` to your PS5 over `port 9021` using your ELF loader or payload manager.
   - *(Optional Controller Companion)* If you also use **Garlic Save Companion** (`PPSA99137`), it automatically detects whether Garlic SaveMgr is running on `127.0.0.1:8082` and launches `garlic-savemgr.elf` if needed.
3. **Open the Web UI:**
   - On a PC, phone, or tablet connected to the same network, open any web browser and navigate to:
     ```text
     http://<YOUR_PS5_IP>:8082
     ```
   - At startup, Garlic SaveMgr reads `/system_data/priv/mms/app.db` so your save list displays **actual game titles** (e.g., `ASTRO BOT`) grouped into collapsible folders rather than raw Title IDs alone, with color-coded **PS5** (green), **PS4** (blue), and **BACKUP** (yellow) badges.

---

## 2. Core Features & Safe Save Management

### A. Understanding Encrypted vs. Decrypted Saves (Zero-Loss Rules)
Garlic SaveMgr handles both encrypted console images and decrypted save folders/ZIPs cleanly:

- **Encrypted Save Exports (`_enc`):**
  - **PS5 saves:** Exports the raw encrypted save image directly from the console.
  - **PS4 saves:** Exports a ZIP archive bundling both the encrypted `sdimg_...` save image **and** its `.bin` sealed key companion file when present.
  - *Best for:* Exact 1:1 console backups, rapid restoration to the same account, and automated cloud/USB backups.
- **Decrypted Save Exports (`_dec`):**
  - Mounts the save via `/dev/pfsmgr` (detecting PS4 `0x01` vs. PS5 `0x02` image headers automatically) and extracts the readable inner files and `param.sfo` / `param.json` metadata.
  - *Best for:* Modding saves, transferring progress between different accounts or regions, or inspecting/editing inner save files.

> **Golden Rule Before Modifying Saves:** Always export an **Encrypted (`_enc`)** or **Decrypted (`_dec`)** backup of your existing save *before* importing or overwriting files on the console.

---

### B. Browsing & Editing Live Saves (`Browse` Tab)
Use the **Browse** tab to inspect and edit the files inside any mounted PS5 or PS4 save:

1. **Expand a Game Group:** Click any grouped game title in the save list to expand its individual save slots.
2. **Mount & Browse Files:** Select a save to mount it and view its internal directory structure.
3. **Add, Replace, Download, or Delete Files:**
   - **Drag and drop** files directly into the **Browse** tab (or onto a specific folder row) to add or replace save files.
   - **Right-click** (or use the mobile options menu) on any file to **Download**, **Upload File**, or **Delete**, or right-click empty space to upload new files into the current directory.
4. **Bulk Title & Multi-Game Actions:**
   - Use the **3-dot menu** on any title group to **Export All** (decrypted or encrypted) or run **Cloud Backup All** for every save under that game at once.
   - Or check multiple games in the save list to use the **Bulk Bar** (`Decrypted`, `Encrypted`, or `Cloud`) to generate one clean ZIP per title in a single click.

---

### C. Encrypting & Resigning Saves (`Encrypt` Tab)
Use the **Encrypt** tab when you have a decrypted save folder or ZIP (for example, a save downloaded online or shared by a friend) and need to repack or resign it for your PS5 account:

1. **Upload Folder or ZIP:** Select a decrypted save folder (via browse or drag-and-drop) or a decrypted ZIP archive. Garlic SaveMgr automatically recovers `param.sfo` geometry (`TITLE_ID`, `SAVEDATA_DIRECTORY`, etc.) and creates a fresh PFS image (PPR format for PS4 saves, native PFS for PS5 saves).
2. **Resign to Your Account (`Account ID` & `User ID`):**
   - Garlic SaveMgr patches both the **Account ID** (at offset `0x15C`) and the **`user_id`** (`uint32_t` at offset `0x660` in `param.sfo`).
   - **Automatic Foreground User (Recommended):** Leave the **User ID** field blank to automatically assign the save to the PS5 user profile currently signed in on your console.
   - **Manual Target User:** Enter a specific Account ID / User ID if preparing a save for another local profile.
3. **Download Repacked Save:** Download the newly encrypted, resigned save image (named after your uploaded folder) ready for import.

---

### D. Importing Saves Safely (`Import Save` Tab)
Use the **Import Save** tab to write decrypted save folders or backup ZIPs onto your PS5:

1. **Select Target User & Save:** Verify which PS5 user account is active and select the decrypted save folder or encrypted/restorable backup ZIP you want to import.
2. **Verify Metadata & Overwrite Prompt:** Garlic SaveMgr validates the save container and SFO metadata before writing and displays a clear success or error report.
3. **Close the Game First:** Never import or overwrite save data while that game is actively running or suspended in the background—close the game completely from the PS5 switcher first so the console does not overwrite your imported save when the game exits.

---

## 3. Multi-Destination Backups & Retention (`Settings` Tab)

Garlic SaveMgr can write timestamped, restorable ZIP backups (`<Target>/<TitleID>/<user|all>/<YYYYMMDD-HHMMSS>_<save>.zip`) to **multiple destinations simultaneously** from a single packaged archive (`/data/garlic/tmp`), writing to a `.tmp` file first and atomically renaming to `.zip` only when complete so interrupted writes never leave corrupt archives.

### Supported Backup Destinations
1. **Local PS5 Storage (`local`):** Saves encrypted/restorable ZIPs directly on the PS5 SSD (default: `/data/garlic/backups`).
2. **USB Drive (`usb`):** Saves encrypted/restorable ZIPs directly to a connected USB drive (default: `/mnt/usb0/garlic-backups`).
3. **Local / Remote FTP Server (`ftp`):** Uploads directly from the PS5 to any passive FTP server on your network or NAS (such as a PC folder or Docker FTP container).
4. **Google Drive (`google_drive` in `browser` mode):** Queues backup ZIPs in `/data/garlic/cloud_queue/` on the PS5; whenever you open the **Settings** tab in a PC/phone browser, Garlic SaveMgr automatically uploads queued backups to your Google Drive folder:
   - **Personal My Drive Folder:** Choose **Browser OAuth Token** in **Settings** and paste a Drive-scoped OAuth access token.
   - **Google Shared Drive / Workspace:** Use **Service Account** JSON credentials and share the target Drive folder ID with the service account email.
   - Click **Test Drive Access** (or **Test FTP**) in **Settings** to confirm permissions before relying on backups.

### Automatic Backup Pruning (`keep_last`)
To prevent old backups from filling up your PS5 SSD or USB drive, set **`Keep last N backups per title`** (`backup_targets.keep_last`) in **Settings -> Backup Destinations**:
- **`0` (Default):** Keeps every backup forever.
- **`1` to `1000` (Recommended: `3` to `5`):** After a new backup ZIP is written successfully to `local` or `usb`, Garlic SaveMgr keeps only the **N newest ZIPs** for that exact title/user/save series and automatically deletes older ones (logging every cleanup). The newly created ZIP is always preserved even if the PS5 system clock changes.

---

## 4. Automating Backups on Game Close (`auto_backup`)

You can configure Garlic SaveMgr to **automatically back up your saves every time you close a game**, with zero manual steps after initial setup.

### How Automatic Watcher Works
- When `auto_backup.enabled` is turned on, Garlic SaveMgr runs a background watcher thread on the PS5.
- It monitors the active running game via PS5 LNC symbols (with automatic `mtime` file polling fallback), snapshots your watched save timestamps/sizes when a game launches, waits **`settle_seconds`** (default `15` seconds) after you close the game so the PS5 finishes flushing save writes, and then automatically packages and distributes the updated save to every enabled destination (`local`, `usb`, `ftp`, and/or the `google_drive` browser queue).

### Step-by-Step Automation Setup
1. Open **`http://<PS5_IP>:8082`** and go to the **Settings** tab (or edit `/data/garlic/cloud.json` directly via FTP/File Manager).
2. **Add Watched Title IDs (`watch_titles`):**
   - Enter the Title IDs of the games you want automatically backed up (for example: `["PPSA01234", "CUSA12345"]`).
   - *Note:* When `watch_titles` is populated, both automatic watcher backups and manual cloud uploads focus specifically on your watched list. Leave `watch_titles` empty (`[]`) if you want manual cloud actions unrestricted across all titles.
3. **Enable Destinations & Retention:**
   - Enable **`usb`** (`/mnt/usb0/garlic-backups`), **`local`** (`/data/garlic/backups`), **`ftp`**, and/or **`google_drive`**.
   - Set **`keep_last`** to `5` so you always have your last 5 checkpoints per game without running out of space.
4. **Enable Auto Backup:**
   - Toggle **Auto Backup** on (`"enabled": true`) with `"poll_seconds": 5` and `"settle_seconds": 15`, then click **Save Settings**.

### Reference `/data/garlic/cloud.json` Configuration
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

## 5. Optimal Usage & Anti-Loss Checklist

1. **Autoload `garlic-savemgr.elf` at Boot:** Add `garlic-savemgr.elf` to `ps5_autoloader/autoload.txt` so the background watcher and web UI (`port 8082`) are active every time you jailbreak—especially important in case a kernel panic ever requires a console reset.
2. **Use Dual-Destination Backups (`local` + `usb` or `ftp`):** Enable both `local` and `usb` (or `ftp`) in **Backup Destinations** so your saves exist both on the console and off-console on external/PC storage.
3. **Always Keep `settle_seconds` at `15` or Higher:** Give the PS5 at least `15` seconds after closing a game before shutting down or unplugging USB storage so the watcher finishes compressing and renaming `.tmp` -> `.zip`.
4. **Never Import Over an Open Game:** Always close the target game completely before importing or replacing saves in **Browse** or **Import Save**.
5. **Re-launch After Rest Mode if Needed:** On some firmware/payload setups, background payloads do not persist across Rest Mode—check `http://<PS5_IP>:8082` after waking from Rest Mode and re-send `garlic-savemgr.elf` if the web UI is not responding.