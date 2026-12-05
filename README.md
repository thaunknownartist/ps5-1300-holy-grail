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

## How to Jailbreak & Run Homebrew / FPKGs on FW 13.00

1. **Prepare the USB drive:** Extract `AIO.zip` to a FAT32/exFAT USB drive and plug it into your PS5.
2. **Trigger the entry point / autoloader:** Use your configured entry method (such as `download0.dat` for Y2JB autoloader or `webkit-autoloader-installer.elf` / `ps5_autoloader/` payload sequence) for firmware 13.00.
3. **Load kernel / homebrew enablement payloads:** Ensure `kstuff.elf` and `OnionHEN.elf` (along with `pldmgr.elf`, `shadowmountplus.elf`, or `nanodns.elf` as needed) are loaded in the proper order for your setup.
4. **Launch homebrew / FPKG installer:** Open **ProsperoStore (`PPSA99000`)** from `homebrew/PPSA99000` (or your payload manager / package installer) to install and launch supported homebrew and FPKG titles.

> Always verify `SHA256SUMS.txt` and check each upstream project's release notes for firmware 13.00 compatibility details before running payloads.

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
