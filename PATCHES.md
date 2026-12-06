# PS5 Firmware 13.00 Patching & NeoEnabler Guide (`PATCHES.md`)

A complete operational reference for using **PS Patch System** (`illusionyy/ps-patch-system`) and **NeoEnabler** (`gasb07/NeoEnabler`) in the PS5 Firmware 13.00 bundle (`AIO.zip` / `ps5-1300-usb-stage.zip`).

> **Scope & Safety Note:** Always keep Sony update domains and unwanted app update prompts blocked via your DNS setup (see `README.md` Section 1). Test game patches and clock/memory adjustments incrementally, and verify console logs when troubleshooting stability.

## Table of Contents

1. [Architecture & How the Two Tools Work Together](#1-architecture--how-the-two-tools-work-together)
2. [Staged Files, Paths & Web Interfaces](#2-staged-files-paths--web-interfaces)
3. [Boot Sequence & Payload Ordering (`autoload.txt`)](#3-boot-sequence--payload-ordering-autoloadtxt)
4. [PS Patch System Workflow (`Port 23900`)](#4-ps-patch-system-workflow-port-23900)
5. [NeoEnabler Workflow (`Port 8765`)](#5-neoenabler-workflow-port-8765)
6. [PS4 Pro Mode, 8 GiB Budget, 4K/120 Hz & Clock Boosts](#6-ps4-pro-mode-8-gib-budget-4k120-hz--clock-boosts)
7. [Managing Collections & Patch Backups](#7-managing-collections--patch-backups)
8. [Troubleshooting & Recovery](#8-troubleshooting--recovery)
9. [Quick Reference Checklist](#9-quick-reference-checklist)

## 1. Architecture & How the Two Tools Work Together

In the PS5 FW 13.00 bundle, patching and PS4 Pro enhancement are split across two complementary components:

* **PS Patch System (`illusionyy/ps-patch-system`):**
  * Applies XML-defined patches to PS4 and PS5 executables at launch (`eboot.bin` / `(s)elf` targets).
  * Patches `shellcore` so `/data` is accessible within the sandbox and hosts a web control interface on port `23900`.
  * Reads XML patch definitions from `/data/user/patches/xml_orbis` (PS4) and `/data/user/patches/xml_prospero` (PS5).

* **NeoEnabler (`gasb07/NeoEnabler`):**
  * Hooks into `ps-patch-system` to enable PS4 Pro mode, higher resolution/FPS patches, 8 GiB memory budget switching (supported experimentally on FW 13.00), and CPU/GPU clock boost controls for PS4 games that lack native PS4 Pro support.
  * Hosts its own web management panel on port `8765` (and exposes a shortcut in the PS5 **Media** tab).
  * Depends on `ps-patch-system` being loaded first—if `ps-patch-system` is missing or loaded *after* `neo-manager.elf`, NeoEnabler reports that `ps-patch-system` is not loaded and cannot apply patch/Pro enhancements.

## 2. Staged Files, Paths & Web Interfaces

### Staged Payloads & Autoloader Entries

When staged via `AIO.zip`, `ps5-1300-usb-stage.zip`, `setup.bat`, or `setup.sh`, the following files are placed on the USB root and `ps5_autoloader/`:

| Payload / File | Purpose | Notes |
| --- | --- | --- |
| `patch-bundle-loader-prospero.elf` | PS Patch System loader for PS5 (`prospero`) | Must load **before** `neo-manager.elf` |
| `neo-manager.elf` | NeoEnabler payload & web UI server | Loads **after** `patch-bundle-loader-prospero.elf` |
| `ps5_autoloader/autoload.txt` | Boot-time payload load list | Normalized to `LF` line endings by `setup.bat` / `setup.sh` |

*(Note: If an upstream release provides an uncompressed `patch-bundle-prospero.elf` asset and compressed loader extraction has trouble on a specific setup, that uncompressed asset is also available in the release assets.)*

### Key Console Paths & Network Ports

| Resource | Path / Endpoint | Purpose |
| --- | --- | --- |
| PS Patch System Web UI | `http://<PS5_IP>:23900` *(or `http://127.0.0.1:23900` on console)* | Enable/disable XML patches and manage patch state |
| NeoEnabler Web UI | `http://<PS5_IP>:8765` *(or `http://127.0.0.1:8765` on console)* | Configure PS4 game patches, clocks, 8 GiB mode, and logs |
| PS4 Patch XML Directory | `/data/user/patches/xml_orbis` | XML patches for PS4 titles |
| PS5 Patch XML Directory | `/data/user/patches/xml_prospero` | XML patches for PS5 titles |
| Patch Backup Cache | `/data/user/patch_backup` | Cached patch data; clear via FTP if a patched game hangs/exits at splash |
| NeoEnabler XML Backups | `/data/neo-enabler/xml-backup/` | Rolling backups (last 5) created when merging patches |
| NeoEnabler Logs | `/data/neo-enabler/neo.log` & `/data/neo-enabler/kernel.log` | Application and kernel diagnostics for bug reports/checks |

## 3. Boot Sequence & Payload Ordering (`autoload.txt`)

On every cold boot of the PS5 on FW 13.00:

1. Trigger your entry point (`Y2JB` via YouTube `v01.000.030` on an activated profile, or `WebKit Autoloader` / ELF loader on port `9021`).
2. Ensure `kstuff.elf` (`kstuff-ng`) and `OnionHEN.elf` load first, followed by supporting tools and ending with:
   ```text
   ...
   patch-bundle-loader-prospero.elf
   neo-manager.elf
   ```
3. Confirm both `patch-bundle-loader-prospero.elf` and `neo-manager.elf` are present in `ps5_autoloader/autoload.txt` and that `autoload.txt` uses `LF` line endings (automatically handled by `setup.bat` and `setup.sh`).

> **Rest Mode Reminder:** Depending on firmware and entry state, background daemons and web servers may not persist identically across **Rest Mode**. After waking from Rest Mode, verify ports `23900` and `8765` respond and re-run payloads if needed.

## 4. PS Patch System Workflow (`Port 23900`)

1. **Verify payload readiness:** Make sure `patch-bundle-loader-prospero.elf` has loaded cleanly after `kstuff.elf` and `OnionHEN.elf`.
2. **Pin the shortcut (optional):** In the PS5 **Media** tab, open the **Options** menu on the patch shortcut and select **Keep in Home** so it remains accessible from the home screen. *(If removed or forgotten, uninstall the shortcut and re-send the payload to restore it.)*
3. **Install XML patch files:**
   * Place PS4 `.xml` patch files into `/data/user/patches/xml_orbis`.
   * Place PS5 `.xml` patch files into `/data/user/patches/xml_prospero`.
4. **Toggle patches in the Web UI:**
   * Open `http://<PS5_IP>:23900` from a PC/phone browser or the PS5 browser.
   * Select the target title/patch entries and enable the patches you want before launching the game.
5. **Launch your game:** Start the game after confirming the desired patches are active.

## 5. NeoEnabler Workflow (`Port 8765`)

1. **Load in order:** Always load `patch-bundle-loader-prospero.elf` first, then load `neo-manager.elf` (on port `9021` or via `autoload.txt`). Watch for the PS5 notification confirming NeoEnabler is enabled.
2. **Open the NeoEnabler panel:** Navigate to `http://<PS5_IP>:8765` in a browser on your network or open the **NeoEnabler** shortcut in the PS5 **Media** tab.
3. **Select game & patches:**
   * Under **Games**, browse or search (by game name or Title ID) for installed PS4 titles matching a supported patch version (on internal or USB storage).
   * Tick the patch entries you want to enable. Changes apply directly to `ps-patch-system` settings—there is no separate save button for individual patch toggles.
4. **Update patch definitions:** Use the **Game patches** update action in the panel to pull fresh patch definitions when needed.
5. **Inspect live status & logs:** Check the **Status** view for active PS4 Pro mode, 8 GiB memory state, and the currently running game, and use **Logs** (`neo.log` and `kernel.log` under `/data/neo-enabler/`) when diagnosing issues.

## 6. PS4 Pro Mode, 8 GiB Budget, 4K/120 Hz & Clock Boosts

* **Automatic PS4 Pro & 8 GiB Switching:**
  * When launching a PS4 title, NeoEnabler evaluates enabled patches and switches into PS4 Pro mode and/or an **8 GiB memory budget** (supported experimentally on FW 13.00) when a selected patch requires it.
  * Once the game closes, the memory budget returns to the standard `5.25 GiB` allocation.

* **Always-On / Override Options (`Advanced`):**
  * If you want PS4 Pro mode or the 8 GiB budget kept active regardless of per-patch flags, check the **Advanced** options carefully and test stability per game.
  * Only **one** resolution patch entry should be active per game at a time.

* **4K & 120 Hz Display Settings:**
  * When enabling `4K` / high-resolution patches, set the PS5 video output resolution to **`2160p`** in **Settings > Screen and Video > Video Output**.
  * For high-refresh / `120 Hz` modes, ensure your display and HDMI cable support `120 Hz` and verify the game/patch supports the target frame rate.

* **CPU & GPU Clock Boosts:**
  * In the **CPU clock** tab, use **Apply boost** to enable higher PS4 CPU clock behavior (`3.2–3.5 GHz` target range vs. `2.84 GHz` base); settings save with **Save Settings** and apply when the next PS4 game launches.
  * In the **GPU clock** tab, set your target frequency (up to `2200 MHz` on standard PS5 or `2350 MHz` on PS5 Pro) and save settings. Note that sustained real-world clocks reported by the SMU (for example around `2155–2200 MHz` during gameplay) can vary with thermal/power headroom and operate independently of CPU boost and Pro/8 GiB flags.

## 7. Managing Collections & Patch Backups

* **Multi-Game Collections:** When managing a collection/bundle where a game starts in a first entry and transitions into another, make sure the required resolution/patch flags are enabled across the relevant entries (newer NeoEnabler versions handle multi-entry collections cleanly without clobbering sibling entries).
* **Backup History:** NeoEnabler retains rolling backups of modified XML files under `/data/neo-enabler/xml-backup/` (up to the last 5 backups), allowing you to inspect or restore prior XML states if a patch update behaves unexpectedly.

## 8. Troubleshooting & Recovery

| Symptom | Likely Cause | Fix / Recovery Steps |
| --- | --- | --- |
| NeoEnabler shows `"ps-patch-system not loaded"` | `neo-manager.elf` loaded before `patch-bundle-loader-prospero.elf`, or `ps-patch-system` failed to load | Load `patch-bundle-loader-prospero.elf`, click **Quit** in the NeoEnabler panel, and re-send `neo-manager.elf` (and fix `autoload.txt` order). |
| Game hangs or shuts down at splash screen | Stale cached patch data or incompatible patch version for game update | Connect via FTP, delete files in `/data/user/patch_backup`, reboot the PS5, reload payloads, and verify patch vs. game version match. |
| 4K patch doesn't output at 4K | PS5 output resolution set below `2160p` or conflicting resolution patch ticked | Set PS5 video output to `2160p`, ensure only one resolution patch is active for the title, and relaunch. |
| Port `23900` or `8765` unreachable | Payload not loaded, wrong PS5 IP, or Rest Mode state issue | Verify PS5 IP address, confirm payloads ran after cold boot or Rest Mode wake, and check `neo.log` / `kernel.log`. |
| Unexpected game crashes after enabling boost/8 GiB | Aggressive clock target or experimental 8 GiB / patch conflict | Disable GPU/CPU boost or 8 GiB override for that title, test with default settings, and check `/data/neo-enabler/neo.log`. |

## 9. Quick Reference Checklist

* [ ] `kstuff.elf` and `OnionHEN.elf` load first, followed by `patch-bundle-loader-prospero.elf` and then `neo-manager.elf`.
* [ ] PS4 XML patches are in `/data/user/patches/xml_orbis`; PS5 XML patches are in `/data/user/patches/xml_prospero`.
* [ ] PS5 display output is set to `2160p` when using 4K patches, with only one resolution patch enabled per game.
* [ ] Stale files in `/data/user/patch_backup` are cleared if a patched game hangs at splash, and `/data/neo-enabler/xml-backup/` is checked if rolling back merged XMLs.