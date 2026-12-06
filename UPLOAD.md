# PS5Upload — Complete Guide for PS5 Firmware 13.00 (`UPLOAD.md`)

**PS5Upload** (`phantomptr/ps5upload`) is a companion utility and console helper for jailbroken PS5 consoles. Within the PS5 Firmware 13.00 release bundle (`AIO.zip` / `ps5-1300-usb-stage.zip`), it streamlines network transfers, `.pkg` / FPKG installation, save and media backups, file management, game format conversion, payload dispatching, power actions, Remote Play, **Play Room** sessions, and **PS5Upload Minion** on-console control.

- **Upstream Repository:** [phantomptr/ps5upload](https://github.com/phantomptr/ps5upload)
- **Website & Downloads:** [ps5upload.phantomptr.com](https://ps5upload.phantomptr.com)
- **Author / Credit:** `phantomptr`
- **Staged Bundle Payload:** `ps5upload.elf` (placed at the USB root and `ps5_autoloader/` by `sync-bundle.yml`, `setup.bat`, and `setup.sh`)
- **Key Ports & Endpoints:** `9021` (ELF loader), `9120` (encrypted **AVA1** helper session), `9180` (**PS5Upload Minion** UI at `http://127.0.0.1:9180`), `9181`–`9187` (internal helper ports), `19113` (Docker web UI)

> **FW 13.00 Safety & Network Note:** Keep Sony update domains and unwanted app update prompts blocked via your DNS setup (`README.md` Section 1) before running entry points or network tools. Always verify a game's required firmware, backport/fakelib status, and `kstuff-ng` / `ShadowMountPlus` compatibility before launching titles on FW 13.00.

## Table of Contents

1. [Bundle Position, Load Order & Rest Mode Behavior](#1-bundle-position-load-order--rest-mode-behavior)
2. [Quick Start & Pairing with Your PS5](#2-quick-start--pairing-with-your-ps5)
3. [PS5Upload Minion (On-Console Controller UI)](#3-ps5upload-minion-on-console-controller-ui)
4. [Complete Feature Walkthrough](#4-complete-feature-walkthrough)
   - [A. Upload & Install (Games, Archives & `.pkg` / FPKGs)](#a-upload--install-games-archives--pkg--fpkgs)
   - [B. Games Library & Per-Game Actions](#b-games-library--per-game-actions)
   - [C. File Manager, Saves/Media Backups & Multi-Device Sync](#c-file-manager-savesmedia-backups--multi-device-sync)
   - [D. Workshop (Game Format Conversion)](#d-workshop-game-format-conversion)
   - [E. Payload Manager & Power Controls](#e-payload-manager--power-controls)
   - [F. Remote Play, Play Room & Share with a Friend](#f-remote-play-play-room--share-with-a-friend)
   - [G. Remote Access Outside Your Home (Tailscale)](#g-remote-access-outside-your-home-tailscale)
5. [Troubleshooting & Diagnostics](#5-troubleshooting--diagnostics)
6. [Quick Reference Checklist](#6-quick-reference-checklist)

---

## 1. Bundle Position, Load Order & Rest Mode Behavior

In the PS5 FW 13.00 bundle, `ps5upload.elf` is staged automatically via `setup.bat` (Windows) or `setup.sh` (Linux / macOS) and listed in `ps5_autoloader/autoload.txt` after core jailbreak and mount/DNS payloads:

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

### Key Rules for FW 13.00
- **Load `kstuff.elf` and `OnionHEN.elf` First:** `kstuff.elf` must be active before installing or running fake packages (`.pkg` / FPKGs) or homebrew, and `OnionHEN.elf` should load once per cold boot after `kstuff.elf`. Never load duplicate `kstuff` instances or conflicting toolboxes.
- **Coordinate with `ShadowMountPlus`:** Keep `ShadowMountPlus` plugin files under `/data/OnionHEN/plugins/` and `/data/shadowmount/config.ini` restricted to homebrew and image locations so game mounting and home-screen shortcuts do not conflict.
- **Cold Boot vs. Rest Mode:** Depending on firmware and entry state, background daemons and listening ports (`9021`, `9120`, `9180`) may not persist cleanly across **Rest Mode**. If a transfer or connection stalls after waking from Rest Mode, check port/helper status first and re-trigger your entry point / reload `ps5upload.elf` if needed.

---

## 2. Quick Start & Pairing with Your PS5

1. **Trigger entry point & core payloads:** Boot your FW 13.00 entry point (such as **Y2JB** via YouTube `v01.000.030` on an offline-activated profile, or **WebKit Autoloader**), confirm ELF loader access on **port `9021`**, and ensure `kstuff.elf` and `OnionHEN.elf` are active.
2. **Note your PS5 local IP:** Check **Settings > Network > Connection Status > View Connection Status** (wired Ethernet is strongly recommended for large game transfers and Remote Play).
3. **Launch a PS5Upload client:**
   - **Desktop or Mobile:** Open PS5Upload on Windows, macOS, Linux, Android, or iPhone.
   - **Self-Hosted Web UI (Docker / NAS):** Run `ghcr.io/phantomptr/ps5upload-engine-webui:latest` and open **port `19113`** in your browser.
4. **Connect & start `ps5upload.elf`:**
   - Open **Connection** in PS5Upload and select **Add a PS5** (via local network scan or manual IP entry).
   - Send/load `ps5upload.elf` (via **Send payload / Send helper**, USB / `ps5_autoloader/`, or `autoload.txt`).
   - Once running, the helper pairs over an encrypted **AVA1** session (**port `9120`**) and displays a ready status (**Ready for uploads**).

---

## 3. PS5Upload Minion (On-Console Controller UI)

While `ps5upload.elf` is running, it serves **PS5Upload Minion** on the console at **`http://127.0.0.1:9180`** (also reachable from its PS5 home screen tile) with DualSense controller navigation:

- **Direct Console Operation:** Browse installed games and drives, manage files, and install `.pkg` files straight from the PS5 without keeping a PC or phone active.
- **Background Queue & Space-Saving Extraction:** Runs queued copies and installs sequentially—even after leaving the Minion screen—shows live throughput and ETA, and can clean up archives during extraction so large titles generally need only around their own size in free space.

---

## 4. Complete Feature Walkthrough

### A. Upload & Install (Games, Archives & `.pkg` / FPKGs)
Use **Upload & Install** to send games, dumps, archives, and packages to internal SSD or external USB storage:

1. **Supported Formats & Sources:**
   - **Formats:** Extracted game folders, mount/disk images (`.exfat`, `.ffpkg`, `.ffpfs`), `.zip` / `.7z` / `.rar` archives (extracted on the fly), PS4 `.pkg` files, and PS5 fake packages (base games, updates, and DLC).
   - **Sources:** Local PC/mobile storage, attached USB drives, direct URLs, network shares (**SMB, NFS, FTP, SFTP, or WebDAV**), or **console-to-console** transfers from another paired PS5.
2. **Transfer Engine Features:**
   - **Resumable Transfers with Verification:** Checks transferred data and resumes automatically if Wi-Fi drops, the client closes, or the console enters Rest Mode.
   - **Small-File Packing:** Batches many small files during transfer to reduce per-file I/O overhead.
   - **Pre-Flight Space Check:** Verifies free capacity on the target drive before starting.
3. **Package Installation Modes (`.pkg` / FPKGs):**
   - **Stream & Install (Recommended):** Streams `.pkg` contents directly to the PS5 installer without storing a temporary `.pkg` copy on the console first.
   - **Upload & Install:** Copies the `.pkg` to PS5 storage first, then installs it.
   - *Note:* Fake/debug packages require `kstuff-ng` (`kstuff.elf`) to be loaded. Official system/NPXS updates must still be installed through **Settings > Debug Settings > Game > Package Installer**.

---

### B. Games Library & Per-Game Actions
The **Games** view lists installed titles and mounted games across internal and external storage. Selecting a game card lets you:

- **Launch or Close** the title remotely.
- **Mount / Add to Home Screen** (working alongside **ShadowMountPlus** and **Kraken Mount** workflows—see `README.md` for path and plugin rules).
- **Move Between Drives** (transfer between PS5 internal SSD and extended/USB storage).
- **Back Up, Dump, or Convert** installed titles *(see `DUMP.md` for full dumping workflows)*.
- **Organize, De-duplicate & Clean Up** storage drives and leftover staging files.

---

### C. File Manager, Saves/Media Backups & Multi-Device Sync
- **Remote File Manager:** Browse, upload, download, rename, move, inspect, and delete files or folders on PS5 storage from desktop, mobile, or browser clients.
- **Save Data & Media Backups:** Back up and restore game saves, screenshots, and video clips to a PC or NAS *(see `GARLIC.md` for dedicated save management workflows)*.
- **Multi-Device Sync & Daily Backups:** Connect multiple clients and Docker web UIs to the same PS5 concurrently without pairing codes, track active jobs in **Devices**, and use automatic daily settings backups to both the engine and console.

---

### D. Workshop (Game Format Conversion)
Use **Workshop** to convert game folders and images between formats (such as `.exfat`, `.ffpkg`, `.ffpfs`, and debug fake packages):

- **Direct Network Output:** Stream converted images or folders straight to an **SMB, NFS, FTP, SFTP, or WebDAV** destination without keeping an extra copy on local disk.
- **Batch Queue:** Chain multiple format conversions and pass completed outputs directly into **Upload & Install**.

---

### E. Payload Manager & Power Controls
- **Payload Manager:** Send `.elf` or `.bin` payloads to **port `9021`**, save favorite payloads, and run multi-payload startup sequences in order.
- **Power Controls:** Remotely trigger **Rest Mode**, **Reboot**, **Shut Down**, or **Wake over the Network** (including optional automatic profile sign-in).

---

### F. Remote Play, Play Room & Share with a Friend
- **Remote Play & Virtual DualSense:** Stream your PS5 display and control gameplay from desktop, mobile, or browser with controller support.
- **Play Room (Online Co-Op):** Host a **Play Room** so friends can join local multiplayer sessions from a browser, the PS5Upload app, or another PS5 via **PS5Upload Play**.
- **Share with a Friend:** Generate a time-limited link (`1 hour`, `24 hours`, or `7 days`) to transfer game saves, screenshots/clips, cheats, controller profiles, or homebrew directly to an approved friend's PS5Upload client. *(Commercial retail games cannot be shared peer-to-peer.)*

---

### G. Remote Access Outside Your Home (Tailscale)
Enable Tailscale under **Connection > Tailscale** (or **Settings > This PS5**) to reach your PS5 securely over your Tailnet (`100.x.y.z`) when away from home:

- Reach PS5Upload and Remote Play across your Tailnet.
- Optionally expose specific ports over Tailscale (such as **`2121`** for FTP or **`8084`** for a payload web UI) while keeping internal helper ports (`9181`–`9187`) protected.

---

## 5. Troubleshooting & Diagnostics

- **Cannot Pair or Reach Helper (`port 9120` / `port 9021`):**
  - Confirm your FW 13.00 entry point and ELF loader (`port 9021`) are active, `ps5upload.elf` has been loaded, and both devices are on the same LAN or Tailnet. If the PS5 just woke from Rest Mode, re-verify ports or reload payloads as needed.
- **Package Fails to Install:**
  - Confirm `kstuff.elf` (`kstuff-ng`) is loaded for fake/debug packages, check free space on the destination drive, and use **Settings > Debug Settings > Game > Package Installer** for official/NPXS updates.
- **Transfer, Remote Play, or Play Room Issues:**
  - Check the **Logs** tab (retains 24 hours of diagnostic detail) for readable error descriptions, or switch heavy transfers to wired Ethernet.

---

## 6. Quick Reference Checklist

- [ ] `kstuff.elf` and `OnionHEN.elf` are active before installing/running FPKGs or homebrew, and `ps5upload.elf` is staged via `setup.bat` / `setup.sh` and `autoload.txt`.
- [ ] **Stream & Install** is selected for large `.pkg` files to conserve PS5 SSD space.
- [ ] PS5 local IP is verified and wired Ethernet is used for large transfers or Remote Play.
- [ ] Post-Rest-Mode port availability (`9021`, `9120`, `9180`) and **Logs** are checked if any transfer or connection stalls.
