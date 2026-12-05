# Dump Forge — Complete All-in-One User Guide

**Dump Forge** (`quer3q/ps5-dump-forge`) is a cross-platform toolkit for inspecting, converting, packing, editing, transferring, and installing PS5 game dumps and packages—running natively on a jailbroken PS5 as well as Windows, macOS, and Linux.

- **Upstream Repository:** [quer3q/ps5-dump-forge](https://github.com/quer3q/ps5-dump-forge)
- **Author / Credit:** `quer3q`
- **Included Bundle Payload:** `dumpforge.elf` (located in the USB root and `ps5_autoloader/` when included in the release)

---

## 1. Quick Start & Launching Dump Forge on PS5

1. **Ensure prerequisites are active:** Make sure your PS5 firmware 13.00 entry point is triggered and `kstuff.elf` (`kstuff-ng`) is loaded.
2. **Load `dumpforge.elf`:**
   - **Automatic:** Add `dumpforge.elf` to `ps5_autoloader/autoload.txt` on your USB drive.
   - **Manual:** Send `dumpforge.elf` over your ELF loader (`port 9021`) or launch it from your payload manager.
3. **Open the Interface:**
   - Launch **Dump Forge** from its PS5 home screen icon, **or**
   - Open a web browser on your PS5, phone, or PC and navigate to:
     ```text
     http://<YOUR_PS5_IP>:8095
     ```
   - **Controller Tip:** When using the built-in PS5 browser, press **L2** or **R2** to switch cleanly between top-level tabs.

---

## 2. Supported Formats & Best Format Recommendations

Dump Forge converts **any source format to any target format** using direct streaming—meaning **no temporary staging copy** is created on disk (even when reading an image inside a `.ffpfsc` container or a game inside a compressed archive).

| Format | Description | Best Use Case |
| :--- | :--- | :--- |
| **Game Folder** | Extracted directory (`eboot.bin`, `sce_sys/param.json`, assets) | Fast editing, modding, and direct folder mounting |
| **`.exfat`** | Raw exFAT disk image | Compatibility with exFAT image mounters (`ShadowMountPlus`) |
| **`.ffpkg`** | Flat file package image | Single-file image storage with in-place edit support |
| **`.ffpfs` / `.ffpfsc`** | PFS / compressed PFS container image | Space-saving image storage; streamed directly without unpacking |
| **`.pkg` (Debug FPKG)** | PlayStation installable package (games, updates, DLC) | Best native performance and smallest footprint when firmware allows |
| **`.zip` / `.7z` / `.rar`** | Compressed archives (including multi-part & password-protected) | Browsed, converted, or packed directly as a source without extracting first |

### Optimal Format Selection Guide
- **Best overall performance & native install:** Convert to **Debug FPKG (`.pkg`)** whenever your firmware and `kstuff-ng` setup support installing it.
- **Best space savings without FPKG:** Use **Pack (`zstd` or `LZ4`)** on an extracted game folder, then store as a folder or image.
- **Best for quick file tweaks:** Keep as a **Game Folder**, `.exfat`, or `.ffpkg` so Dump Forge can apply edits in place.

---

## 3. Core Features & How to Use Them

### A. Inspecting Game Cards & Metadata
Whenever you select a folder, image, `.pkg`, or archive, Dump Forge displays a detailed **Game Card** before you run any job:
- **Title, Cover Art, & Title ID** parsed directly from `sce_sys/param.json`.
- **Required Firmware & Backport Firmware:** Automatically detects both the base required firmware and any backported firmware inside `fakelib/`.
- **Embedded DLC & Additional Content:** Identifies bundled DLCs and clearly labels standalone **DLC** or **Update** dumps (dumps with a valid `param.json` and no `eboot.bin`), allowing you to edit them or pack them into a debug FPKG.
- **Interrupted Job Recovery:** If a previous transfer or build was interrupted, leftover `.part` files are listed directly under the game card so you can clean them up safely.
- **Non-Destructive Safety:** Dump Forge never modifies your source dump during inspection or conversion—OS junk files (`.DS_Store`, `._*`) are automatically skipped rather than deleted, and invalid filenames are flagged up front instead of silently renamed.

---

### B. Convert Tab (Streamed Any-to-Any Conversion)
Use the **Convert** tab to change a dump from one format to another without needing double the storage space.

1. **Choose Source:** Pick a local folder, image (`.exfat`, `.ffpkg`, `.ffpfs`, `.ffpfsc`), `.pkg`, archive (`.zip`, `.7z`, `.rar`), or a remote game on a paired device/NAS.
2. **Choose Target Format & Destination:** Select your output format and destination drive (or remote paired device).
3. **Verification Mode:**
   - **Fast Sampled Verification (Default):** Writes output to a `.part` file, reads back sampled blocks to verify integrity, and renames it to its final filename.
   - **Full Byte-for-Byte Verification (Optional):** Reads back and verifies every byte before finalizing—recommended for USB drives or network transfers.

---

### C. Pack Tab (`zstd` and `LZ4` Asset Compression)
The **Pack** tab shrinks large game asset files into compressed packs while keeping the game directly playable on the console via a runtime library (`fakelib/libSceAmpr.sprx`).

1. **Select a Game Folder:** Choose an unpacked game dump in the **Pack** tab.
2. **Choose Compression Format & Level:**
   - **`zstd` Pack:** Compresses AMPR game assets to near-FPKG sizes with fast runtime decompression.
   - **`LZ4` Pack:** Compresses assets using built-in rules with three selectable compression levels:
     - **Fast (Plain LZ4 — Default):** Fastest packing speed and lowest CPU overhead.
     - **Medium (`LZ4 HC 9`):** Balanced file size reduction and pack time.
     - **Max (`LZ4 HC 12`):** Smallest `LZ4` pack size (takes longer to build).
3. **Runtime Injection (`fakelib/libSceAmpr.sprx`):** Dump Forge pairs the packed assets with the `libSceAmpr.sprx` runtime in `fakelib/` (supporting the custom `ampr-emu` runtime for fast load speeds) so the PS5 decompresses assets seamlessly while playing.
4. **Unpacking & Re-converting:** A packed game can be unpacked back to raw files at any time or converted directly into any other image/folder format just like an unpacked dump.

---

### D. Storage Tab (Library, File Explorer & PS5 Package Installer)
The **Storage** tab centralizes all local and connected drive management across three views:

1. **Library:**
   - Scans your chosen folders (on PC) or all connected PS5 internal/external drives.
   - Lets you launch **Edit**, **Convert**, or **Pack** in one click, or delete a game after confirmation.
2. **File Explorer:**
   - Full file manager to browse, rename, move, and delete files and folders on your drives.
   - **Multi-Device Tabs (Desktop):** When paired with one or more online PS5 consoles, each PS5 appears as its own tab next to **This device**. Drag and drop files or folders between tabs—or straight from your computer's file manager—to copy them over.
3. **Package Installer (PS5):**
   - Automatically scans and lists **every `.pkg` file** across your PS5's internal storage and connected USB drives along with its resolved game title.
   - Install or delete any `.pkg` directly from the list (or from any `.pkg` row in the File Explorer).

---

### E. Edit Tab (Modify Dumps & Images Safely)
Use the **Edit** tab to apply patches, `fakelib/` backports, mods, or custom files to a game folder or image.

1. **Browse & Stage Changes:**
   - Rename or delete existing files and folders.
   - Add new content via **Add files**, **Add folder**, or drag-and-drop directly onto the file list (dropping onto a folder row places items inside that folder).
   - Replacing an existing file prompts for confirmation, and all staged changes display clear badges (**New**, **Replaced**, **Renamed**).
2. **Undo / Discard Before Writing:**
   - Nothing touches your disk until you click **Apply**.
   - Use **Undo** to revert the last action (including multi-file drops) or **Discard all** to reset every pending edit.
3. **How Changes Are Applied:**
   - **In Place (`.exfat` & `.ffpkg`):** Written directly into the existing image whenever the new files fit within the image's free space (the image file never grows).
   - **Rebuild (Images exceeding free space / compressed images):** Writes a verified new image alongside the original, checks it, and swaps it into place.
   - **Changed Directly (Game Folders):** Applies changes file by file directly inside the folder.

---

### F. Connect Tab (Device Pairing, NAS & On-the-Fly Network Conversion)
The **Connect** tab links your PS5, PC, phone, and network storage without manual staging:

1. **Autodiscovery & Pairing:**
   - Automatically discovers other **Dump Forge** instances (PS5 or PC) on your local network.
   - Supports saved **NAS** shares over **SMB**, **FTP**, and **NFS**, treating them identically to local drives.
2. **On-the-Fly Network Conversion:**
   - Read a game folder or image on one device (for example, your PC or NAS) and stream the converted output (including debug FPKGs) directly onto another device (your PS5) with **zero intermediate copy** on the controlling device.
   - *Note:* When converting *from* a `.pkg` or compressed archive (`.zip`/`.7z`/`.rar`), that source file must reside locally on the device running the conversion.
3. **Remote `.pkg` Installation from PC:**
   - Select a paired online PS5 in **Connect** and click **Install pkg** to pick a `.pkg` stored on your computer—the PS5 installs it directly over the network without copying the `.pkg` to USB first.
4. **Peer-to-Peer File Transfer & Mobile Upload/Download:**
   - Copy files and folders between any two connected devices simultaneously alongside active conversions, with automatic file-size verification and overwrite confirmation.
   - From a phone or tablet browser, use **File Transfer** to upload files straight from your mobile device to your PS5 or download files from the PS5 to your phone.

---

## 4. Optimal Workflow Tips & Best Practices

- **Keep PS5 Storage Clean:** Use on-the-fly conversion from a PC or NAS whenever possible so your PS5 SSD/USB drive only stores the final playable game rather than raw dumps + converted copies.
- **Always Verify Over Wi-Fi / USB:** Keep sampled verification enabled (or enable full byte verification when writing to older USB drives) so corrupted writes are caught before `.part` files are finalized.
- **Check `param.json` & `fakelib/` First:** Before converting or packing a dump, check the Game Card's firmware and `fakelib/` readout to confirm backport files are present for firmware 13.00.
- **Avoid Concurrent Heavy Jobs on PS5:** While Dump Forge runs in the background on PS5, avoid launching heavy 3D games while a large `LZ4 HC 12` / `zstd` pack or full-image conversion is running so CPU and I/O stay dedicated to the job.