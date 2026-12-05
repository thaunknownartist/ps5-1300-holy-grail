# PS5 Firmware 13.00 Release Bundle (`sync-bundle.yml`)

Automated GitHub Actions workflow that pulls the latest releases from upstream PS5 homebrew and autoloader repositories, stages a ready-to-use USB layout, verifies archive integrity and SHA-256 checksums, and publishes a rolling release with `AIO.zip`.

---

## Quick Start (Recommended: `AIO.zip`)

1. Open the latest `bundle-YYYYMMDD` release on the **Releases** page.
2. Download **`AIO.zip`** (or **`ps5-1300-usb-stage.zip`**) and **`SHA256SUMS.txt`**.
3. Verify the archive checksum before extracting:
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
4. Extract **`AIO.zip`** to the root of a **FAT32 or exFAT** formatted USB drive.
5. Insert the USB drive into the PS5 and follow the steps below.

---

## USB Staging Structure

The staged bundle organizes files so both autoloaders and homebrew folders are easy to locate:

```text
/ (USB Root)
├── README_BUNDLE.txt
├── kstuff.elf
├── OnionHEN.elf
├── shadowmountplus.elf
├── nanodns.elf
├── pldmgr.elf
├── webkit-autoloader-installer.elf
├── download0.dat
├── shadowmount_config.ini          # When present in templates/
├── ps5_autoloader/
│   ├── kstuff.elf
│   ├── OnionHEN.elf
│   ├── shadowmountplus.elf
│   ├── nanodns.elf
│   ├── pldmgr.elf
│   ├── webkit-autoloader-installer.elf
│   └── autoload.txt                # When present in templates/
└── homebrew/
    └── PPSA99000/                  # Extracted ProsperoStore package
```

`AIO.zip` includes the staged USB layout above plus `RELEASE_NOTES.md` and `SHA256SUMS.txt`.

---

# PS5 Firmware 13.00 Jailbreak & FPKG Guide

Simple all-in-one guide for setting up the PS5 firmware 13.00 bundle (`AIO.zip`), configuring DNS first, triggering an entry point, loading payloads, and running homebrew or FPKG titles.

## 1. Configure DNS First (Before Any Entry Point)

Set your PS5 DNS **before** opening entry points or exploits so you stay on firmware 13.00 and block unwanted updates.

- **Initial entry / hosting setup:** In **Settings -> Network -> Settings -> Set Up Internet Connection -> Advanced Settings**, set **DNS Settings** to **Manual**. Use your host/PC IP as **Primary DNS** (with **Secondary DNS** set to `0.0.0.0`) when hosting `ps5-webkit-autoloader` locally, or use **Automatic** only temporarily while staging if needed.
- **Local blocking (`nanoDNS`):** Once `nanodns.elf` is active on the PS5, confirm `/data/nanodns/nanodns.ini` has `bind6=off` and blocks `youtube.com` and `*.youtube.com`, then set PS5 **Primary DNS** to `127.0.0.1` so local DNS blocking handles traffic on-console.

## 2. Prepare the USB Drive (`AIO.zip`)

1. Download **`AIO.zip`** (or **`ps5-1300-usb-stage.zip`**) and **`SHA256SUMS.txt`** from the latest `bundle-YYYYMMDD` release.
2. Verify the checksum:
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
3. Format a USB drive as **exFAT** (or **FAT32**), extract **`AIO.zip`** to the USB root, and plug it into your PS5.

## 3. Trigger Entry Point & Load Payloads (FW 13.00)

1. **Trigger your entry point:** Launch your configured entry method—such as **WebKit Autoloader** (`webkit-autoloader-installer.elf`) or **Y2JB** (`download0.dat` on YouTube `v01.000.030` for FW 12.60–13.20).
2. **Load `kstuff` before `OnionHEN`:** Load `kstuff.elf` (`kstuff-ng`) **first**, then load `OnionHEN.elf` once per cold boot (`OnionHEN` requires `kstuff` to already be loaded and should not run alongside conflicting toolboxes).
3. **Load supporting payloads as needed:** Include `pldmgr.elf`, `shadowmountplus.elf`, and `nanodns.elf` according to your `ps5_autoloader/autoload.txt` order. Keep `shadowmount` plugin files under `/data/OnionHEN/plugins/` and `/data/shadowmount/config.ini` restricted to homebrew paths.

## 4. Install & Run Homebrew / FPKGs

1. Open **OnionHEN Toolbox -> File Browser** to install `.pkg` / FPKG files with `kstuff-ng` active, and use the toolbox for system options like fan control.
2. Launch **ProsperoStore (`PPSA99000`)** from `homebrew/PPSA99000` on the home screen to browse and run homebrew apps.
   
---

## Upstream Sources & Credits

| Component | Repository | Credit |
| :--- | :--- | :--- |
| OnionHEN | [aydencharles/onionHEN](https://github.com/aydencharles/onionHEN) | `aydencharles` |
| kstuff-ng | [EchoStretch/kstuff-ng](https://github.com/EchoStretch/kstuff-ng) | `EchoStretch` (with `sleirsgoevy` & contributors) |
| ShadowMountPlus | [drakmor/shadowMountPlus](https://github.com/drakmor/shadowMountPlus) | `drakmor` |
| ProsperoStore (`PPSA99000`) | [darkxex/ProsperoStore](https://github.com/darkxex/ProsperoStore) | `darkxex` |
| PS5 WebKit Autoloader | [itsPLK/ps5-webkit-autoloader](https://github.com/itsPLK/ps5-webkit-autoloader) | `itsPLK` |
| PS5 Y2JB Autoloader | [itsPLK/ps5-y2jb-autoloader](https://github.com/itsPLK/ps5-y2jb-autoloader) | `itsPLK` (forked from `Gezine/Y2JB`) |
| Y2JB Installer | [jamesst20/ps5-y2jb-installer](https://github.com/jamesst20/ps5-y2jb-installer) | `jamesst20` |
| PS5 Payload Manager | [itsPLK/ps5-payload-manager](https://github.com/itsPLK/ps5-payload-manager) | `itsPLK` |
| nanoDNS | [drakmor/nanoDNS](https://github.com/drakmor/nanoDNS) | `drakmor` |

---

## Repository Templates & Workflow Notes

* **Optional templates:** Place `templates/autoload.txt` and `templates/shadowmount_config.ini` in the repository to automatically copy them into the staged USB bundle when present.
* **SHA-256 checkout & verification:** `.github/workflows/sync-bundle.yml` initializes the runner workspace with `--object-format=sha256`, validates all `.zip` archives with `unzip -tq`, checks required staging entries, generates `SHA256SUMS.txt`, and publishes or updates the daily `bundle-YYYYMMDD` release.
