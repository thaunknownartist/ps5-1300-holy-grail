# PS5 Base (Fat) Firmware 13.00 — Complete Beginner's Holy Grail Guide

A self-hosted, start-to-finish guide and automated release hub for taking an unboxed **PS5 Base (Fat) on Firmware 13.00** to a permanent **Y2JB + Relapse** setup running **OnionHEN**, **Kstuff-NG**, **ShadowMountPlus**, and **ProsperoStore** (`PPSA99000`).

> **Important Rules Before Starting**
> - **Stay on Firmware 13.00:** Disable automatic system updates immediately.
> - **Active Network Required:** Relapse on FW 10.20–13.60 requires an active Wi-Fi or Ethernet link to your router (internet access is not needed).
> - **No Conflicting Toolboxes:** Do **not** run `etaHEN`, CheatRunner, PHU Tools, YonCore, or Kylin Core alongside **OnionHEN**.
> - **Legal Ownership:** Only use homebrew and personal backups you legally own.

---

## Quick Start (Arch Linux)

1. Download the single setup script from this repository:
   ```bash
   curl -fLO [https://raw.githubusercontent.com/thaunknownartist/ps5-1300-holy-grail/main/setup.sh](https://raw.githubusercontent.com/thaunknownartist/ps5-1300-holy-grail/main/setup.sh)
   chmod +x setup.sh
   ./setup.sh
This downloads the verified latest-bundle release hosted right here in Releases and extracts a ready-to-copy ~/ps5-1300-holy-grail-work/usb_stage/ folder.
Step-by-Step Setup (Unboxed FW 13.00 PS5 → Installed fPKGs)
Step 1: Initial PS5 Unbox & Network Prep
Finish initial console setup offline (skip PSN sign-in).
Confirm firmware 13.00 under Settings → System → System Software → Console Information.
Disable Download Update Files Automatically and Install Update Files Automatically under Settings → System → System Software → System Software Update and Settings.
Set the accurate current date and time under Settings → System → Date and Time (required for ProsperoStore HTTPS catalog checks).
Connect to your local router via Ethernet or Wi-Fi and note your PS5's local IP address under Settings → Network → Connection Status.
Step 2: Stage 1 — Initial Jailbreak via WebKit + Relapse
On your Arch Linux PC, start the local DNS bootstrap host:
./setup.sh bootstrap
On your PS5, go to Settings → Network → Settings → Set Up Internet Connection, select Advanced Settings → DNS Settings: Manual, set Primary DNS to your Arch PC's IP (Secondary DNS: 0.0.0.0), and connect.
Open Settings → User's Guide and Health and Safety → User's Guide.
Wait for the Relapse WebKit/kernel exploit chain to finish installing WebKit Autoloader onto your home screen, reboot the PS5, and revert DNS to Automatic temporarily.
Step 3: Stage 2 — Permanent Y2JB + Relapse Entry (YouTube v01.000.030)
Launch WebKit Autoloader on your PS5 and start elfldr.elf inside Payload Manager (http://<PS5_IP>:8084) so port 9021 is listening.
On your Arch PC, launch the Y2JB Installer GUI:
./setup.sh y2jb-gui
Enter your PS5 IP and complete the four guided steps:
Fake-activate your local PS5 user and apply fake PSN sign-in.
Install the PS5 YouTube PKG (v01.000.030) for firmware 13.00.
Place download0.dat into /user/download/PPSA0165*/.
Enable YouTube update blocking and reboot your PS5.
Launching YouTube from the home screen now triggers Relapse directly without a browser or PC.
Step 4: Copy Staged USB Files & Lock DNS with nanoDNS
Format a USB drive as exFAT and copy all contents of ~/ps5-1300-holy-grail-work/usb_stage/ to the root of the USB drive:
/ps5_autoloader/autoload.txt (shadowmountplus.elf → 3s → kstuff.elf [kstuff-ng] → nanodns.elf → OnionHEN.elf → pldmgr.elf)
/homebrew/PPSA99000/ (ProsperoStore)
shadowmount_config.ini (copy to /data/shadowmount/config.ini if customizing scan paths)
Plug the USB drive into the PS5 and launch YouTube.
Verify /data/nanodns/nanodns.ini sets bind6=off and blocks youtube.com / *.youtube.com, then set your PS5 Primary DNS to 127.0.0.1 so YouTube can never overwrite download0.dat.
Step 5: Install fPKGs, Browse Homebrew & Manage Your Console
Install PS4/PS5 fPKGs: Open OnionHEN Toolbox → File Browser (in PS5 Settings or the home-screen shortcut) to browse /data or USB storage and install .pkg files. Kstuff-NG executes installed fPKGs natively, including Rest Mode support.
System Management: Use OnionHEN Toolbox for Fan Control, Rest Mode recovery, and game patches/cheats.
Homebrew Storefront: Launch ProsperoStore (PPSA99000, mounted onto your home screen by ShadowMountPlus) to browse, install, and update homebrew apps directly on the PS5.
Upstream Credits & Sources
aydencharles/onionHEN
EchoStretch/kstuff-ng
drakmor/shadowMountPlus
darkxex/ProsperoStore
itsPLK/ps5-webkit-autoloader
itsPLK/ps5-y2jb-autoloader
jamesst20/ps5-y2jb-installer
itsPLK/ps5-payload-manager
drakmor/nanoDNS EOF
git add . git commit -m "Initial commit: PS5 FW 13.00 Holy Grail Guide + Auto-Bundler"

echo "==> Creating GitHub repository {GH_USER}/{REPO_NAME} and pushing..." gh repo create "{GH_USER}/{REPO_NAME}" --public --source=. --remote=origin --description "PS5 Base (Fat) FW 13.00 All-in-One Setup Guide & Automated Release Mirror (Relapse + Y2JB + OnionHEN + Kstuff-NG + ShadowMountPlus + ProsperoStore)" --push

echo "==> Triggering initial GitHub Actions bundle build..." gh workflow run sync-bundle.yml --repo "{GH_USER}/{REPO_NAME}"

echo "" echo "" echo "DONE! Your repository is live at:" echo " https://github.com/{GH_USER}/{REPO_NAME}" echo "" echo "Watch the initial release bundle build at:" echo " https://github.com/{GH_USER}/{REPO_NAME}/actions" echo ""
