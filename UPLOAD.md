# PS5Upload — Complete All-in-One User Guide

**PS5Upload** (`phantomptr/ps5upload`) is an all-in-one companion app and console helper for jailbroken PS5 consoles. It handles resumable game transfers, `.pkg` / FPKG installation, save & media backups, file management, game conversion, payload management, Remote Play, and co-op **Play Room** sessions from Windows, macOS, Linux, Android, iPhone, a self-hosted Docker web UI, or directly on the PS5 via **PS5Upload Minion**.

- **Upstream Repository:** [phantomptr/ps5upload](https://github.com/phantomptr/ps5upload)
- **Website & Downloads:** [ps5upload.phantomptr.com](https://ps5upload.phantomptr.com)
- **Author / Credit:** `phantomptr`
- **Included Bundle Payload:** `ps5upload.elf` (located in the USB root and `ps5_autoloader/` when included in the release)

---

## 1. Quick Start & Pairing with Your PS5

1. **Ensure prerequisites are running on your PS5:**
   - Trigger your firmware 13.00 jailbreak entry point so an ELF loader is listening on **port `9021`**.
   - Make sure **`kstuff.elf` (`kstuff-ng`)** is loaded first if you plan to install or launch fake packages (`.pkg` / FPKGs) or homebrew. *(Do not load a second copy of `kstuff` if `kstuff` or `OnionHEN` is already active.)*
   - Note your PS5's IP address under **Settings -> Network -> View Connection Status** (a wired Ethernet connection is recommended for the fastest transfers).
2. **Install or Open the PS5Upload Client:**
   - **Desktop / Mobile:** Install the PS5Upload app on Windows, macOS, Linux, Android, or iPhone.
   - **Self-Hosted Web UI (NAS / Docker):** Run `ghcr.io/phantomptr/ps5upload-engine-webui:latest` and open port **`19113`** in any browser.
3. **Connect & Start the Helper (`ps5upload.elf`):**
   - Open **Connection** in PS5Upload and click **Add a PS5** (auto-scan your local network or enter the PS5 IP manually).
   - Click **Send payload / Send helper** (or load `ps5upload.elf` from your USB drive / `autoload.txt`).
   - Once the helper starts on the PS5, it pairs automatically over an encrypted **AVA1** connection (**port `9120`**) and the status indicator turns green (**Ready for uploads**).

---

## 2. PS5Upload Minion (On-Console Controller UI)

When `ps5upload.elf` is running, it also hosts **PS5Upload Minion** directly on the console at **`http://127.0.0.1:9180`** (with its own home screen tile) designed specifically for the DualSense controller:

- **No PC Required:** Browse installed games and drives, manage files, and install `.pkg` files straight from your PS5.
- **Background Queue & Cleanup:** Runs queued game copies and installs one after another—even when the Minion page is closed—showing transfer speed, time remaining, and optional archive deletion as it unpacks so a game only requires roughly its own size in free space.

---

## 3. Core Features & How to Use Them

### A. Upload & Install (Games, Archives, & `.pkg` / FPKGs)
Use **Upload & Install** to send any supported format to your PS5 internal SSD or external USB storage:

1. **Supported Sources:**
   - Extracted game folders, disk/mount images (`.exfat`, `.ffpkg`, `.ffpfs`), `.zip` / `.7z` / `.rar` archives (unpacked automatically on the fly), PS4 `.pkg` files, and PS5 fake packages (base games, updates, and DLC).
   - Pull directly from your computer, an external USB drive, a direct download URL, a network share (**SMB, NFS, FTP, SFTP, or WebDAV**), or **console-to-console** from another paired PS5.
2. **Smart Transfer Engine:**
   - **Resumable & Verified:** Runs at full network speed with file verification. If Wi-Fi drops, the app closes, or the PS5 enters Rest Mode, transfers resume from where they left off without losing progress.
   - **Small-File Packing:** Automatically packs thousands of tiny game files together during transfer so transfer speeds never stall.
   - **Pre-Flight Free-Space Check:** Verifies target drive space before sending data.
3. **Package Installation Modes (`.pkg` / FPKGs):**
   - **Stream & Install (Recommended):** Streams the `.pkg` straight into the PS5 installer without storing a duplicate copy on the PS5 drive first.
   - **Upload & Install:** Copies the `.pkg` to the PS5 first and then installs it.
   - *Note:* PS5Upload installs debug/fake packages (requires `kstuff-ng` active on the PS5). System firmware/NPXS updates must still be installed via **Settings -> Debug Settings -> Game -> Package Installer**.

---

### B. Games Library & Per-Game Actions
The **Games** tab lists every installed game and mounted title across your PS5's internal and external drives. Open any game card to:

- **Launch or Close** the game remotely right from its card.
- **Mount / Add to Home Screen** (integrates cleanly with **ShadowMount+** and **Kraken Mount** workflows).
- **Move Between Drives** (internal SSD <-> extended/USB storage).
- **Back Up, Dump, or Convert** installed titles.
- **Organize, De-duplicate, & Clean Up** drives and leftover staging files.

---

### C. File Manager & Saves / Media Backups
- **File Manager:** Full remote file browser for your PS5 drives—upload, download, rename, move, inspect, and delete files or folders from desktop, mobile, or browser.
- **Save Data & Media Backups:** Back up and restore game saves, screenshots, and video clips safely to your computer or NAS.
- **Multi-Device Sync & Daily Settings Backup:** Multiple computers, phones, and Docker web UIs can connect to the same PS5 simultaneously without pairing codes, see active jobs in **Devices**, and automatically back up settings daily to both the engine and the console.

---

### D. Workshop (Game Format Conversion)
Use **Workshop** to convert game folders and images between formats (such as `.exfat`, `.ffpkg`, `.ffpfs`, and debug fake packages):

- **Direct Network Output:** Write converted images or folders straight to a network server (**SMB, NFS, FTP, SFTP, or WebDAV**) without storing a copy on your computer.
- **Batch Queue:** Queue multiple conversions one after another and automatically pass each finished output straight into **Upload & Install**.

---

### E. Payload Manager & Power Controls
- **Payload Manager:** Send any `.elf` or `.bin` payload to your PS5 (`port 9021`), save favorite payloads, and run multi-payload startup sequences in order.
- **Power Controls:** Put your PS5 into **Rest Mode**, **Reboot**, **Shut Down**, or **Wake over the Network** (with optional automatic sign-in to your user profile).

---

### F. Remote Play, Play Room, & Share with a Friend
- **Remote Play & Virtual DualSense:** Stream your PS5 screen and play from anywhere on desktop, mobile, or browser with native controller support.
- **Play Room (Online Co-Op):** Open a **Play Room** so friends can join your local multiplayer game from a web browser, the PS5Upload app, or their own PS5 using **PS5Upload Play**.
- **Share with a Friend:** Generate an expiring link (`1 hour`, `24 hours`, or `7 days`) to send game saves, screenshots/clips, cheats, controller profiles, or homebrew apps directly to a friend's PS5Upload client once you approve them. *(Retail commercial games are blocked from peer sharing.)*

---

### G. Remote Access Outside Your Home (Tailscale)
In **Connection -> Tailscale** (or **Settings -> This PS5**), you can enable Tailscale on the PS5 to reach your console securely away from home:

- Connect to PS5Upload and Remote Play over your Tailnet (`100.x.y.z`).
- Optionally expose specific console ports over Tailscale (such as **`2121`** for FTP or **`8084`** for a payload web UI) while keeping PS5Upload's internal ports (`9181`–`9187`) protected.

---

## 4. Optimal Workflow & Best Practices

1. **Always Load `kstuff.elf` First:** Load `kstuff.elf` (`kstuff-ng`) once per cold boot before launching `ps5upload.elf` if you intend to install or run FPKGs and homebrew.
2. **Use Stream & Install for Large `.pkg` Files:** Choose **Stream & Install** whenever installing large `.pkg` files so you do not need double the free space on your PS5 SSD.
3. **Prefer Wired Ethernet for Large Games:** Plug both your PS5 and host PC/NAS into Ethernet for maximum transfer and Remote Play stability.
4. **Use Logs for Troubleshooting:** If a transfer, Remote Play session, or Play Room connection hits a snag, check the **Logs** tab (which retains detailed diagnostics for 24 hours) for plain-English explanations.