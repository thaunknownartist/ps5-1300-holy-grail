# Dump Forge — Complete Guide for PS5 Firmware 13.00 (`DUMP.md`)

**Dump Forge** (`quer3q/ps5-dump-forge`) is a game dump inspection, conversion, packaging, and installation utility for jailbroken PS5 consoles. Within the PS5 Firmware 13.00 release bundle (`AIO.zip` / `ps5-1300-usb-stage.zip`), it runs an embedded web interface on **port `8095`** so you can inspect game metadata, convert between folder, image, and package formats, compress assets, and install `.pkg` / FPKG files from a browser on your PS5 or local network.

- **Upstream Repository:** [quer3q/ps5-dump-forge](https://github.com/quer3q/ps5-dump-forge)
- **Author / Credit:** `quer3q`
- **Staged Bundle Payload:** `dumpforge.elf` (located at the USB root and in `ps5_autoloader/` when staged via `setup.bat` or `setup.sh`)
- **Default Web UI Address:** `http://<YOUR_PS5_IP>:8095` (or `http://127.0.0.1:8095` on-device)

> **FW 13.00 Safety & Compatibility Note:** Keep Sony update domains and unwanted app update prompts blocked via your DNS setup (`README.md` Section 1) before triggering entry points or running network/homebrew tools. Always verify each game's required firmware, backport/fakelib status, and `kstuff-ng` / `ShadowMountPlus` state before installing or launching titles on FW 13.00.

## Table of Contents

1. [Bundle Position, Quick Start & Rest Mode Behavior](#1-bundle-position-quick-start--rest-mode-behavior)
2. [Inspecting Games & Metadata (`Storage`)](#2-inspecting-games--metadata-storage)
3. [Converting Between Folders, Images & Packages (`Convert`)](#3-converting-between-folders-images--packages-convert)
4. [Compressing Assets & Installing `.pkg` / FPKGs (`Pack` & `Connect`)](#4-compressing-assets--installing-pkg--fpkgs-pack--connect)
5. [Troubleshooting & Recovery](#5-troubleshooting--recovery)
6. [Quick Reference Checklist](#6-quick-reference-checklist)

---

## 1. Bundle Position, Quick Start & Rest Mode Behavior

In the PS5 FW 13.00 bundle, `dumpforge.elf` is staged automatically via `setup.bat` (Windows) or `setup.sh` (Linux / macOS) and listed in `ps5_autoloader/autoload.txt` in sequence:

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
3. **Start `dumpforge.elf`:** It loads automatically if included in `ps5_autoloader/autoload.txt`, or can be sent manually over **port `9021`** from a PC/mobile payload sender or payload manager.
4. **Open the Web UI:** Launch Dump Forge from its PS5 icon or open `http://<YOUR_PS5_IP>:8095` in a browser on your PS5 or local network. In the PS5 console browser, use **L2** and **R2** to switch between sections/tabs.
5. **Cold Boot vs. Rest Mode:** Depending on firmware and entry state, background ELF payloads and web UI servers (`port 8095`) may not persist cleanly across **Rest Mode**. After waking from Rest Mode, verify `http://<YOUR_PS5_IP>:8095` responds and reload `dumpforge.elf` over port `9021` if needed.

---

## 2. Inspecting Games & Metadata (`Storage`)

Use the **Storage** view (**Library** and **File Explorer**) to review installed games, mounted titles, and storage drives before dumping, converting, or cleaning up files:

1. **Browse Library & Drives:** Inspect titles across internal and external storage along with directory contents in the file explorer.
2. **Check Metadata & Firmware/Backport Requirements:** Review `param.json` and title metadata—including required firmware, backport/fakelib details, and embedded DLC—to ensure compatibility with your FW 13.00 environment.
3. **Verify Free Space:** Check remaining capacity on the destination drive before starting large conversions, packing jobs, or package installations so temporary or output files do not run out of space.

---

## 3. Converting Between Folders, Images & Packages (`Convert`)

Use the **Convert** workflow to transform game dumps and titles between layouts without leaving stray temporary copies behind:

1. **Select Source & Target Format:** Choose your source title/folder/image and select the target format—such as extracted folders, mount/disk images (`.exfat`, `.ffpkg`, `.ffpfs`, `.ffpfsc`), or package layouts.
2. **Coordinate with `ShadowMountPlus`:** When working with mountable images or home-screen entries, keep `ShadowMountPlus` plugins under `/data/OnionHEN/plugins/` and `/data/shadowmount/config.ini` restricted to homebrew and image locations so mount paths stay clean and conflict-free.
3. **Clean Up Temporary Artifacts:** Confirm temporary staging or intermediate files are removed once a conversion completes so storage stays tidy.

---

## 4. Compressing Assets & Installing `.pkg` / FPKGs (`Pack` & `Connect`)

- **Asset Compression (`Pack`):** Use **Pack** to apply `zstd` or `LZ4` compression to game assets where supported, balancing storage savings against load/decompression behavior on your target setup.
- **Package Installation & Remote Control (`Connect`):** With `kstuff.elf` (`kstuff-ng`) active for fake/debug packages, install `.pkg` / FPKG files through the PS5 **Package installer** view or connect from a computer/browser to manage installations and transfers over your local network. *(For official/NPXS updates, use **Settings > Debug Settings > Game > Package Installer** as appropriate.)*

---

## 5. Troubleshooting & Recovery

- **Cannot Reach `http://<YOUR_PS5_IP>:8095`:**
  - Verify `dumpforge.elf` is loaded on the PS5, check the console's current local IP address, and confirm your browser device is on the same local network.
- **Web UI Unreachable After Rest Mode:**
  - Background ELF services may stop or lose state across Rest Mode depending on firmware and entry point—re-send `dumpforge.elf` over port `9021` (or re-run your autoloader) after waking the PS5.
- **Package Install Fails or Title Will Not Launch:**
  - Confirm `kstuff.elf` (`kstuff-ng`) is loaded before installing or launching FPKGs, check target drive free space, and verify the title's firmware, backport/fakelib, and patch/mount state on FW 13.00.
- **Storage Filling Up During Conversions or Dumps:**
  - Check available space in **Storage** before starting large jobs and remove any leftover staging/intermediate files after conversion.

---

## 6. Quick Reference Checklist

- [ ] `kstuff.elf` and `OnionHEN.elf` are loaded first, and `dumpforge.elf` is staged via `setup.bat` / `setup.sh` and ordered properly in `ps5_autoloader/autoload.txt`.
- [ ] Title metadata (`param.json`), firmware/backport/fakelib requirements, and drive free space are checked before converting or installing.
- [ ] `http://<YOUR_PS5_IP>:8095` is accessible (and re-verified after waking from Rest Mode, using **L2 / R2** in the PS5 browser to switch tabs).
- [ ] Temporary conversion files are cleaned up and `kstuff-ng` is active before installing or launching `.pkg` / FPKG titles.
