# Dump Forge — Complete All-in-One User Guide

**Dump Forge** (`quer3q/ps5-dump-forge`) is a cross-platform toolkit for inspecting, converting, packing, editing, transferring, and installing PS5 game dumps, updates, DLCs, and packages—running natively on a jailbroken PS5 as well as on Windows, macOS, and Linux.

- **Upstream Repository:** [quer3q/ps5-dump-forge](https://github.com/quer3q/ps5-dump-forge)
- **Author / Credit:** `quer3q`
- **Included Bundle Payload:** `dumpforge.elf` (located at the USB root and in `ps5_autoloader/` when staged by the bundle)
- **Default Web UI Port:** `8095` (`http://<YOUR_PS5_IP>:8095`)

---

## Table of Contents

1. [Quick Start & Launching Dump Forge on PS5](#1-quick-start--launching-dump-forge-on-ps5)
2. [Supported Formats & Choosing the Right Format](#2-supported-formats--choosing-the-right-format)
3. [Complete Feature Walkthrough](#3-complete-feature-walkthrough)
   - [A. Game Cards, Metadata & Safety Checks](#a-game-cards-metadata--safety-checks)
   - [B. Convert Tab (Streamed Any-to-Any Conversion)](#b-convert-tab-streamed-any-to-any-conversion)
   - [C. Pack Tab (`zstd` and `LZ4` Asset Compression)](#c-pack-tab-zstd-and-lz4-asset-compression)
   - [D. Storage Tab (Library, File Explorer & Package Installer)](#d-storage-tab-library-file-explorer--package-installer)
   - [E. Edit Tab (Safe In-Place & Rebuilt Modifications)](#e-edit-tab-safe-in-place--rebuilt-modifications)
   - [F. Connect Tab (Pairing, NAS & Network Workflows)](#f-connect-tab-pairing-nas--network-workflows)
4. [Optimizing Dump Forge for PS5 FW 13.00 Homebrew](#4-optimizing-dump-forge-for-ps5-fw-1300-homebrew)
5. [Troubleshooting & Recovery](#5-troubleshooting--recovery)

---

## 1. Quick Start & Launching Dump Forge on PS5

1. **Prepare your jailbreak & kernel patches:** Trigger your entry point (such as **Y2JB** on an activated profile or **WebKit Autoloader**) and ensure `kstuff.elf` (`kstuff-ng`) is loaded first.
2. **Load `dumpforge.elf`:**
   - **Autoloader:** Add `dumpforge.elf` to `ps5_autoloader/autoload.txt` on your USB drive so it loads automatically.
   - **Manual / Network:** Send `dumpforge.elf` to your PS5 ELF loader (typically port `9021`) or launch it from your payload manager.
3. **Open the Dump Forge interface:**
   - Launch **Dump Forge** directly from its PS5 home screen icon, **or**
   - Open a web browser on your PS5, phone, or PC and go to:
     ```text
     http://<YOUR_PS5_IP>:8095
     ```
4. **Navigate efficiently:**
   - On the built-in PS5 browser, press **L2** or **R2** to cycle cleanly between top-level tabs (**Convert**, **Pack**, **Storage**, **Edit**, **Connect**).
   - You can also run Dump Forge on a PC (Windows, macOS, or Linux) to manage libraries, pair with your PS5 over the network, and stream conversions or `.pkg` installs remotely.

---

## 2. Supported Formats & Choosing the Right Format

Dump Forge converts **any supported source format to any target format** using direct streaming—meaning **no temporary staging copy** is written to disk, even when reading an image inside an `.ffpfsc` container or a game inside a compressed archive.

| Format | Type | Best Use Case | Trade-offs & Notes |
| :--- | :--- | :--- | :--- |
| **Game Folder** | Extracted directory (`eboot.bin`, `sce_sys/param.json`, assets) | Modding, inspecting files, and direct folder mounting | Uses more individual files/inodes than a single image or `.pkg` |
| **`.exfat`** | Raw exFAT disk image | Compatibility with exFAT image mounters (such as `ShadowMountPlus`) | Fixed image size unless rebuilt; supports in-place edits within free space |
| **`.ffpkg`** | Flat file package image | Single-file image storage with in-place edit support | Supports in-place edits when changes fit free space; rebuilds if needed |
| **`.ffpfs` / `.ffpfsc`** | PFS / compressed PFS container image | Space-saving image container with direct streaming support | Streamed directly without unpacking; rebuilds when edited |
| **`.pkg` (Debug FPKG)** | PlayStation installable package (games, updates, DLC) | Best native PS5 integration and clean footprint when supported | Requires compatible firmware / `kstuff-ng` setup to install |
| **`.zip` / `.7z` / `.rar`** | Compressed archives (including multi-part & password-protected) | Archival storage and direct conversion/browsing without pre-extracting | Read/converted directly; ideal source format on PC/NAS |

### Choosing the Best Format for Your Setup
- **For native PS5 installation & clean home screen management:** Convert to **Debug FPKG (`.pkg`)** when your firmware and `kstuff-ng` setup support installing FPKGs, then install directly via **Storage -> Package Installer** or **Connect -> Install pkg**.
- **For maximum space savings when keeping unpacked/image dumps:** Use **Pack (`zstd` or `LZ4`)** on a game folder to shrink large game assets while keeping runtime decompression via `fakelib/libSceAmpr.sprx`.
- **For frequent file edits or backport/mod tweaking:** Keep dumps as a **Game Folder**, **`.exfat`**, or **`.ffpkg`** so you can inspect `sce_sys/param.json`, manage `fakelib/`, and apply edits quickly.

---

## 3. Complete Feature Walkthrough

### A. Game Cards, Metadata & Safety Checks
Whenever you select a game folder, disk image, `.pkg`, or archive, Dump Forge surfaces a **Game Card** summarizing what is inside before you commit to a job:

- **Identity & Artwork:** Displays the parsed game title, cover art, and Title ID from `sce_sys/param.json`.
- **Firmware & Backport Detection:** Shows both the base required firmware and any backported firmware present inside `fakelib/`.
- **DLC & Standalone Content Detection:** Lists embedded DLCs and identifies standalone **DLC** or **Update** dumps (dumps containing a valid `param.json` without an `eboot.bin`), allowing you to inspect, edit, or pack them into a debug FPKG.
- **Leftover `.part` Recovery:** If an earlier transfer or conversion was interrupted, any partial `.part` files are shown directly under the game card so you can review and clean them up safely.
- **Non-Destructive Safeguards:**
  - Source dumps are **never** modified during inspection or conversion.
  - OS metadata/junk files (such as `.DS_Store` and `._*`) are automatically skipped rather than deleted.
  - Invalid or problematic filenames are flagged up front instead of being silently renamed behind your back.

---

### B. Convert Tab (Streamed Any-to-Any Conversion)
Use the **Convert** tab whenever you want to change a dump's format or move a converted dump to a destination drive without needing duplicate staging space.

1. **Select the Source:** Choose a local folder, disk image (`.exfat`, `.ffpkg`, `.ffpfs`, `.ffpfsc`), `.pkg`, archive (`.zip`, `.7z`, `.rar`), or a remote game exposed by a paired device/NAS.
2. **Choose Target Format & Destination:** Pick the output format and select your target folder, USB drive, or remote destination.
3. **Select Verification Mode:**
   - **Fast Sampled Verification (Default):** Writes output to a `.part` file, checks sampled blocks for integrity, and renames the file to its final name upon success.
   - **Full Byte-for-Byte Verification:** Reads back and verifies every byte before finalizing—recommended for USB flash drives, SD card adapters, or busy network links.
4. **Run Conversion:** Monitor progress and confirm completion cleanly.

---

### C. Pack Tab (`zstd` and `LZ4` Asset Compression)
The **Pack** tab compresses eligible game asset files into packed containers while preserving runtime playability through `fakelib/libSceAmpr.sprx`.

1. **Select a Game Folder:** Choose an unpacked game directory in the **Pack** tab.
2. **Choose Compression Algorithm & Preset:**
   - **`zstd` Pack:** Compresses AMPR game assets to near-FPKG sizes with fast runtime decompression.
   - **`LZ4` Pack:** Compresses assets according to built-in rules with three selectable compression levels:
     - **Fast (Plain LZ4 — Default):** Fastest packing speed and lowest CPU overhead.
     - **Medium (`LZ4 HC 9`):** Balanced balance between archive size reduction and build time.
     - **Max (`LZ4 HC 12`):** Smallest `LZ4` pack output, at the cost of longer packing time.
3. **Runtime Library (`fakelib/libSceAmpr.sprx`):** Dump Forge stages/pairs the packed assets with `libSceAmpr.sprx` in `fakelib/` (including support for the custom `ampr-emu` runtime for fast load speeds) so the PS5 can stream decompressed assets during gameplay.
4. **Unpacking & Format Conversion:** Packed dumps can be unpacked back to raw files or converted directly into other supported formats without losing access to your game.

---

### D. Storage Tab (Library, File Explorer & Package Installer)
The **Storage** tab provides three unified views across local folders, connected drives, and paired consoles:

1. **Library:**
   - Scans configured PC folders or connected PS5 internal/external drives.
   - Provides one-click shortcuts to **Edit**, **Convert**, or **Pack** titles, or delete games after confirmation.
2. **File Explorer:**
   - Browse, rename, move, and delete files and folders across your drives.
   - **Multi-Device Tabs (Desktop):** When paired with one or more online PS5 consoles, each PS5 appears as a tab alongside **This device**. You can drag and drop files or folders between device tabs—or directly from your OS file manager—to transfer them.
3. **Package Installer (PS5):**
   - Scans and lists **every `.pkg` file** on PS5 internal storage and connected USB drives with its resolved title.
   - Lets you install or delete `.pkg` files directly from the list or from any `.pkg` entry in the File Explorer.

---

### E. Edit Tab (Safe In-Place & Rebuilt Modifications)
Use the **Edit** tab when adding backport/mod files, updating `fakelib/` assets, renaming/removing files, or modifying an image safely.

1. **Stage Edits Non-Destructively:**
   - Rename or delete existing files and folders.
   - Add new files or folders using **Add files**, **Add folder**, or drag-and-drop directly onto the file tree (dropping onto a folder places items inside that folder).
   - Overwriting an existing file asks for confirmation, and pending changes are clearly badged as **New**, **Replaced**, or **Renamed**.
2. **Review, Undo, or Discard Before Applying:**
   - Edits remain staged in memory/session until you click **Apply**.
   - Click **Undo** to step back the most recent action (including multi-file drops) or **Discard all** to clear all staged changes.
3. **Understand How Edits Are Written:**
   - **In-Place (`.exfat` & `.ffpkg`):** Applied directly inside the existing image when changes fit within available free space without growing the image file.
   - **Rebuild (Full / Compressed Images or Space Overflow):** Builds a verified replacement image alongside the original, validates it, and swaps it into place.
   - **Direct Folder Edits (Game Folders):** Updates files directly inside the target game directory.

---

### F. Connect Tab (Pairing, NAS & Network Workflows)
The **Connect** tab connects your PS5, PC, mobile browser, and network shares so you can work across devices seamlessly:

1. **Autodiscovery & NAS Shares:**
   - Automatically discovers other active **Dump Forge** instances on your local network.
   - Saves **NAS** connections over **SMB**, **FTP**, and **NFS**, exposing them like local drives.
2. **On-the-Fly Network Conversion:**
   - Stream a game folder or image from a PC or NAS and write the converted result (including debug FPKGs) directly to a paired PS5 with **no intermediate copy** on the controlling device.
   - *Important:* When converting **from** a `.pkg` or compressed archive (`.zip`, `.7z`, `.rar`), that source file must be local to the device performing the conversion.
3. **Direct Remote `.pkg` Install from PC:**
   - Pick a paired online PS5 in **Connect**, choose **Install pkg**, and select a `.pkg` stored on your computer to install it directly over the network without staging it onto a USB drive first.
4. **Simultaneous Transfers & Mobile Browser Support:**
   - Copy files and folders between any two connected devices at the same time—even while conversions are running—with automatic file-size checks and overwrite prompts.
   - Open Dump Forge on a phone or tablet browser and use **File Transfer** to upload files to your PS5 or download files from your PS5 to your mobile device.

---

## 4. Optimizing Dump Forge for PS5 FW 13.00 Homebrew

- **Stream From PC or NAS to Save PS5 Space:** Keep large source archives (`.zip`/`.7z`/`.rar`), raw dumps, and backup libraries on your PC or NAS, and stream converted outputs or `.pkg` installs directly to your PS5 so console SSD/USB space stays focused on playable titles.
- **Verify `param.json` & `fakelib/` Before Launching or Packing:** Check the Game Card firmware and `fakelib/` details first so you know whether a game requires or includes backport files for Firmware 13.00.
- **Match Verification Strength to Media Reliability:** Use default sampled verification for fast local workflows, and switch to **Full Byte-for-Byte Verification** when writing to slower USB flash drives, hubs, or over Wi-Fi.
- **Keep `ShadowMountPlus` Paths Clean:** If you stage `.exfat` or folder dumps for `ShadowMountPlus` alongside `kstuff-ng` and `OnionHEN`, keep custom configs and plugin paths organized and avoid overlapping/conflicting payloads.
- **Dedicate PS5 Resources During Heavy Jobs:** When running large `LZ4 HC 12` / `zstd` packs or big conversions directly on the PS5, avoid launching heavy 3D games simultaneously so CPU and storage I/O remain responsive.

---

## 5. Troubleshooting & Recovery

- **Web UI Not Opening (`http://<YOUR_PS5_IP>:8095`):**
  - Confirm `dumpforge.elf` was loaded after `kstuff.elf` and that both your PS5 and client device are on the same local network/VLAN.
  - Check your PS5's current IP address in **Settings -> Network -> Connection Status -> View Connection Status**.
- **Leftover `.part` Files After an Interrupted Transfer or Conversion:**
  - Open the affected item's **Game Card** to view any leftover `.part` files and remove incomplete partial outputs before retrying.
- **Source Format Limitation During Remote Conversion:**
  - If converting from a `.pkg` or compressed archive (`.zip`, `.7z`, `.rar`), ensure the archive/package is local to the machine running the conversion rather than only on a remote share.
- **Edit Did Not Apply In-Place:**
  - If an `.exfat` or `.ffpkg` image lacks free space for added/larger files—or if you are editing a compressed image—Dump Forge uses a verified rebuild/swap flow instead of forcing an in-place overwrite.
