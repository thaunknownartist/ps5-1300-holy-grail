#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# PS5 Base (Fat) FW 13.00 — All-in-One Setup Script (Arch Linux)
# Primary Host: https://github.com/thaunknownartist/ps5-1300-holy-grail
#
# Subcommands:
#   ./setup.sh                      -> Download bundle from this repo & stage USB
#   ./setup.sh bootstrap            -> Stage 1: WebKit + Relapse DNS server
#   ./setup.sh y2jb-gui             -> Stage 2: Y2JB Installer GUI (AppImage)
#   ./setup.sh build-onionhen       -> Clone & build OnionHEN from source
#   ./setup.sh send <IP> <file.elf> -> Send ELF payload to PS5 port 9021
# ==============================================================================

HOST_REPO="thaunknownartist/ps5-1300-holy-grail"
WORKDIR="${HOME}/ps5-1300-holy-grail-work"
BUNDLE_DIR="${WORKDIR}/bundle"
USB_STAGE_DIR="${WORKDIR}/usb_stage"
SRC_DIR="${WORKDIR}/src"

send_payload() {
  local ps5_ip="${1:-}"
  local elf_path="${2:-}"
  local port="9021"

  if [[ -z "$ps5_ip" || -z "$elf_path" ]]; then
    echo "Usage: $0 send <PS5_IP> <path/to/payload.elf>" >&2
    exit 1
  fi
  if [[ ! -f "$elf_path" ]]; then
    echo "Error: File not found: $elf_path" >&2
    exit 1
  fi

  echo "Sending '$elf_path' to ${ps5_ip}:${port}..."
  if command -v socat >/dev/null 2>&1; then
    socat -t 10 - "TCP:${ps5_ip}:${port}" < "$elf_path"
  else
    nc -w 10 "$ps5_ip" "$port" < "$elf_path"
  fi
  echo "Done."
}

run_bootstrap_host() {
  local host_script
  host_script="$(find "${BUNDLE_DIR}" -maxdepth 1 -name '*webkit-autoloader-host_*.py' | head -n 1)"
  if [[ -z "$host_script" ]]; then
    echo "Error: webkit-autoloader-host_*.py not found. Run '$0' first." >&2
    exit 1
  fi
  local local_ip
  local_ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -n 1)"
  echo "=============================================================================="
  echo "Stage 1: WebKit + Relapse Initial Bootstrap Host"
  echo "Arch Linux Local IP: ${local_ip:-<check 'ip a'>}"
  echo "1. On PS5: Settings -> Network -> Set Up Internet Connection -> Advanced."
  echo "2. Set DNS Settings: Manual -> Primary DNS: ${local_ip:-<YOUR_PC_IP>}, Secondary: 0.0.0.0."
  echo "3. Open Settings -> User's Guide and Health and Safety -> User's Guide."
  echo "4. Wait for WebKit Autoloader installation, then reboot PS5."
  echo "=============================================================================="
  sudo python3 "$host_script"
}

run_y2jb_gui() {
  local appimage
  appimage="$(find "${BUNDLE_DIR}" -maxdepth 1 -name '*linux-amd64.AppImage' | head -n 1)"
  if [[ -z "$appimage" ]]; then
    echo "Error: Y2JB Installer AppImage not found. Run '$0' first." >&2
    exit 1
  fi
  chmod +x "$appimage"
  "$appimage" --appimage-extract-and-run
}

build_onionhen_src() {
  mkdir -p "$SRC_DIR"
  if [[ ! -d "${SRC_DIR}/onionHEN/.git" ]]; then
    git clone --depth 1 "https://github.com/aydencharles/onionHEN.git" "${SRC_DIR}/onionHEN"
  fi
  (
    cd "${SRC_DIR}/onionHEN"
    [[ -f "./scripts/sync_dependencies.sh" ]] && bash ./scripts/sync_dependencies.sh
    if command -v docker >/dev/null 2>&1 && [[ -f "docker-compose.yml" ]]; then
      docker compose build onionhen-build
      docker compose run --rm onionhen-build
    elif [[ -f "./scripts/ps5_cmake.sh" ]]; then
      bash ./scripts/ps5_cmake.sh
    fi
  )
}

case "${1:-}" in
  send)           send_payload "${2:-}" "${3:-}" ; exit 0 ;;
  bootstrap)      run_bootstrap_host ; exit 0 ;;
  y2jb-gui)       run_y2jb_gui ; exit 0 ;;
  build-onionhen) build_onionhen_src ; exit 0 ;;
esac

echo "==> Installing Arch Linux dependencies..."
sudo pacman -Syu --needed --noconfirm \
  curl jq git unzip python socat openbsd-netcat \
  fuse2 webkit2gtk-4.1 gtk3 librsvg libayatana-appindicator

mkdir -p "$BUNDLE_DIR" "$USB_STAGE_DIR"

echo "==> Downloading latest all-in-one bundle from github.com/${HOST_REPO}..."
RELEASE_JSON="$(curl -fsSL -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/${HOST_REPO}/releases/tags/latest-bundle" || true)"

if [[ -n "$RELEASE_JSON" ]] && [[ "$(echo "$RELEASE_JSON" | jq '.assets | length')" -gt 0 ]]; then
  while IFS=$'\t' read -r asset_name asset_url; do
    [[ -z "$asset_name" ]] && continue
    echo "    Downloading: ${asset_name}"
    curl -fL --progress-bar "$asset_url" -o "${BUNDLE_DIR}/${asset_name}"
  done < <(echo "$RELEASE_JSON" | jq -r '.assets[] | [.name, .browser_download_url] | @tsv')

  if [[ -f "${BUNDLE_DIR}/SHA256SUMS.txt" ]]; then
    echo "==> Verifying SHA-256 checksums..."
    (cd "$BUNDLE_DIR" && sha256sum -c SHA256SUMS.txt)
  fi

  if [[ -f "${BUNDLE_DIR}/ps5-1300-usb-stage.zip" ]]; then
    rm -rf "$USB_STAGE_DIR"
    mkdir -p "$USB_STAGE_DIR"
    unzip -q "${BUNDLE_DIR}/ps5-1300-usb-stage.zip" -d "$USB_STAGE_DIR"
  fi
else
  echo "Warning: 'latest-bundle' release not yet published on ${HOST_REPO}."
  echo "Trigger 'Sync & Host PS5 13.00 All-in-One Release Bundle' in GitHub Actions first."
  exit 1
fi

echo ""
echo "=============================================================================="
echo "READY! Staged USB files are in: ${USB_STAGE_DIR}"
ls -la "${USB_STAGE_DIR}"
echo "=============================================================================="
