# PS5Upload — Complete All-in-One User Guide

**PS5Upload** (`phantomptr/ps5upload`) is an all-in-one companion app and console helper for jailbroken PS5 consoles. It handles resumable game transfers, `.pkg` / FPKG installation, save & media backups, file management, game conversion, payload management, Remote Play, and co-op **Play Room** sessions from Windows, macOS, Linux, Android, iPhone, a self-hosted Docker web UI, or directly on the PS5 via **PS5Upload Minion**.

- **Upstream Repository:** [phantomptr/ps5upload](https://github.com/phantomptr/ps5upload)
- **Website & Downloads:** [ps5upload.phantomptr.com](https://ps5upload.phantomptr.com)
- **Author / Credit:** `phantomptr`
- **Included Bundle Payload:** `ps5upload.elf` (located at the USB root and `ps5_autoloader/` when included in the release)
- **Key Ports:** `9021` (ELF loader), `9120` (encrypted **AVA1** helper pairing/control), `9180` (**PS5Upload Minion** on-console UI at `http://127.0.0.1:9180`), `9181`–`9187` (internal helper ports), `19113` (Docker web UI)

---

## Table of Contents

1. [Quick Start & Pairing with Your PS5](#1-quick-start--pairing-with-your-ps5)
2. [PS5Upload Minion (On-Console Controller UI)](#2-ps5upload-minion-on-console-controller-ui)
3. [Complete Feature Walkthrough](#3-complete-feature-walkthrough)
   - [A. Upload & Install (Games, Archives & `.pkg` / FPKGs)](#a-upload--install-games-archives--pkg--fpkgs)
   - [B. Games Library & Per-Game Actions](#b-games-library--per-game-actions)
   - [C. File Manager, Saves/Media Backups & Multi-Device Sync](#c-file-manager-savesmedia-backups--multi-device-sync)
   - [D. Workshop (Game Format Conversion)](#d-workshop-game-format-conversion)
   - [E. Payload Manager & Power Controls](#e-payload-manager--power-controls)
   - [F. Remote Play, Play Room & Share with a Friend](#f-remote-play-play-room--share-with-a-friend)
   - [G. Remote Access Outside Your Home (Tailscale)](#g-remote-access-outside-your-home-tailscale)
4. [Optimizing PS5Upload for PS5 FW 13.00 Homebrew](#4-optimizing-ps5upload-for-ps5-fw-1300-homebrew)
5. [Troubleshooting & Diagnostics](#5-troubleshooting--diagnostics)

---

## 1. Quick Start & Pairing with Your PS5

1. **Prepare your PS5 prerequisites:**
   - Trigger your firmware 13.00 jailbreak entry point so an ELF loader is listening on **port `9021`**.
   - Load **`kstuff.elf` (`kstuff-ng`)** first if you plan to install or run fake packages (`.pkg` / FPKGs) or homebrew. *(Do not load a second copy of `kstuff` if `kstuff` or `OnionHEN` is already active.)*
   - Check your PS5's local IP address under **Settings -> Network -> Connection Status -> View Connection Status** (wired Ethernet is strongly recommended for large game transfers and Remote Play).
2. **Launch a PS5Upload client:**
   - **Desktop or Mobile:** Open the PS5Upload app on Windows, macOS, Linux, Android, or iPhone.
   - **Self-Hosted Web UI (NAS / Docker):** Run `ghcr.io/phantomptr/ps5upload-engine-webui:latest` and open port **`19113`** in your browser.
3. **Connect & start `ps5upload.elf`:**
   - Open **Connection** in PS5Upload and select **Add a PS5** (via local network auto-scan or manual IP entry).
   - Select **Send payload / Send helper** (or load `ps5upload.elf` from your USB drive / `ps5_autoloader/autoload.txt`).
   - Once running on the PS5, the helper pairs automatically over an encrypted **AVA1** session (**port `9120`**) and shows a green status indicator (**Ready for uploads**).

---

## 2. PS5Upload Minion (On-Console Controller UI)

While `ps5upload.elf` is active, it serves **PS5Upload Minion** directly on the console at **`http://127.0.0.1:9180`** (accessible via its own PS5 home screen tile) with DualSense controller-friendly navigation:

- **Standalone Console Control:** Browse installed titles and drives, manage files, and install `.pkg` files directly from the PS5 without needing a PC or phone open.
- **Persistent Queue & Automatic Cleanup:** Executes queued copies and installations sequentially—even if you close the Minion screen—displaying live transfer speed and remaining time, with optional automatic archive cleanup during extraction so a game only needs roughly its own size in free space.

---

## 3. Complete Feature Walkthrough

### A. Upload & Install (Games, Archives & `.pkg` / FPKGs)
Use **Upload & Install** to deploy games, dumps, archives, and packages to your PS5 internal SSD or external USB drive:

1. **Supported Sources & Locations:**
   - **Formats:** Extracted game folders, disk/mount images (`.exfat`, `.ffpkg`, `.ffpfs`), `.zip` / `.7z` / `.rar` archives (unpacked on the fly), PS4 `.pkg` files, and PS5 fake packages (base games, updates, and DLC).
   - **Sources:** Local PC/device storage, attached USB drives, direct download URLs, network shares (**SMB, NFS, FTP, SFTP, or WebDAV**), or **console-to-console** transfers from another paired PS5.
2. **Transfer Engine Reliability:**
   - **Resumable Transfers with Verification:** Validates transferred data and resumes automatically if Wi-Fi drops, the client closes, or the PS5 enters Rest Mode.
   - **Small-File Packing:** Bundles thousands of small game files during transfer so I/O overhead does not bottleneck speeds.
   - **Pre-Flight Free-Space Check:** Checks available space on the destination drive before starting a transfer.
3. **Package Installation Modes (`.pkg` / FPKGs):**
   - **Stream & Install (Recommended):** Streams `.pkg` data directly into the PS5 package installer without keeping a duplicate `.pkg` copy on the PS5 drive first.
   - **Upload & Install:** Copies the `.pkg` to the PS5 storage first and then installs it.
   - *Note:* PS5Upload installs debug/fake packages (requires `kstuff-ng` active on the PS5). Official firmware/NPXS updates must still be installed through **Settings -> Debug Settings -> Game -> Package Installer**.

---

### B. Games Library & Per-Game Actions
The **Games** tab lists installed games and mounted titles across your PS5 internal and external storage. Select any game card to:

- **Launch or Close** the title remotely.
- **Mount / Add to Home Screen** (integrating with **ShadowMount+** and **Kraken Mount** workflows).
- **Move Between Drives** (transfer between PS5 internal SSD and extended/USB storage).
- **Back Up, Dump, or Convert** installed games.
- **Organize, De-duplicate & Clean Up** storage drives and leftover staging files.

---

### C. File Manager, Saves/Media Backups & Multi-Device Sync
- **Remote File Manager:** Browse, upload, download, rename, move, inspect, and delete files or folders on PS5 storage from desktop, mobile, or browser clients.
- **Save Data & Media Backups:** Back up and restore game saves, screenshots, and video clips to your PC or NAS.
- **Multi-Device Sync & Daily Settings Backup:** Connect multiple computers, phones, and Docker web UIs to the same PS5 concurrently without pairing codes, monitor active jobs in **Devices**, and rely on automatic daily settings backups to both the engine and the console.

---

### D. Workshop (Game Format Conversion)
Use **Workshop** to convert game folders and images between formats (such as `.exfat`, `.ffpkg`, `.ffpfs`, and debug fake packages):

- **Direct Network Output:** Stream converted images or folders directly to an **SMB, NFS, FTP, SFTP, or WebDAV** target without storing an extra copy locally on your computer.
- **Batch Conversion Queue:** Queue multiple format conversions in sequence and automatically forward completed outputs into **Upload & Install**.

---

### E. Payload Manager & Power Controls
- **Payload Manager:** Push `.elf` or `.bin` payloads to your PS5 (`port 9021`), bookmark favorite payloads, and run multi-payload startup chains in a defined order.
- **Power Controls:** Remotely trigger **Rest Mode**, **Reboot**, **Shut Down**, or **Wake over the Network** (including optional automatic sign-in to your user profile).

---

### F. Remote Play, Play Room & Share with a Friend
- **Remote Play & Virtual DualSense:** Stream your PS5 screen and control gameplay from desktop, mobile, or browser with native controller support.
- **Play Room (Online Co-Op):** Host a **Play Room** so friends can join local multiplayer sessions from a web browser, the PS5Upload app, or another PS5 via **PS5Upload Play**.
- **Share with a Friend:** Create a time-limited link (`1 hour`, `24 hours`, or `7 days`) to transfer game saves, screenshots/clips, cheats, controller profiles, or homebrew apps directly to an approved friend's PS5Upload client once you approve them. *(Commercial retail games are blocked from peer sharing.)*

---

### G. Remote Access Outside Your Home (Tailscale)
Enable Tailscale under **Connection -> Tailscale** (or **Settings -> This PS5**) to reach your PS5 securely over your Tailnet (`100.x.y.z`) when away from home:

- Access PS5Upload and Remote Play securely across your Tailnet.
- Optionally expose specific console ports over Tailscale (such as **`2121`** for FTP or **`8084`** for a payload web UI) while keeping PS5Upload's internal ports (`9181`–`9187`) protected.

---

## 4. Optimizing PS5Upload for PS5 FW 13.00 Homebrew

1. **Load `kstuff.elf` Before `ps5upload.elf`:** Load `kstuff.elf` (`kstuff-ng`) once per cold boot before launching `ps5upload.elf` whenever installing or launching FPKGs and homebrew.
2. **Use Stream & Install for Large `.pkg` Files:** Prefer **Stream & Install** for large packages so you do not need double the free capacity on your PS5 SSD.
3. **Wire Up Ethernet for Heavy Transfers & Remote Play:** Use wired Ethernet on both your PS5 and host PC/NAS for faster throughput and lower latency.
4. **Combine with `setup.bat` & `autoload.txt`:** Stage `ps5upload.elf` cleanly via `setup.bat` and include it in `ps5_autoloader/autoload.txt` so it is ready right after jailbreaking.

---

## 5. Troubleshooting & Diagnostics

- **Cannot Pair or Reach Helper (`port 9120` / `port 9021`):**
  - Confirm your firmware 13.00 entry point and ELF loader (`port 9021`) are active, `ps5upload.elf` has been sent/loaded, and your client device is on the same network (or connected over your Tailnet).
- **Package Fails to Install:**
  - Verify `kstuff.elf` (`kstuff-ng`) is active for debug/fake packages, confirm sufficient free space exists on the target drive, and use **Settings -> Debug Settings -> Game -> Package Installer** for official system/NPXS updates.
- **Transfer, Remote Play, or Play Room Issues:**
  - Open the **Logs** tab (which keeps detailed diagnostics for 24 hours) for plain-language explanations and error context.
