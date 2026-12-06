#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# PS5 Firmware 13.00 Release Bundle - Unified Staging & Control Center (setup.sh)
# ============================================================================
# Usage:
#   ./setup.sh
#   ./setup.sh -c -t ./ps5_usb_stage
#   ./setup.sh -n -t /media/usb
#   ./setup.sh --no-prompt -f -a ./AIO.zip -t ./ps5_usb_stage
# ============================================================================

DEFAULT_TARGET="./ps5_usb_stage"
TARGET_DIR="$DEFAULT_TARGET"
ARCHIVE_PATH=""
MODE="STAGE"
NO_PROMPT=0
FORCE_OVERWRITE=0
DRY_RUN=0
SKIP_SHA=0
AUTO_FETCH=0
REPO_SLUG="${PS5_BUNDLE_REPO:-iTzChewii/ps5-1300-aio}"

show_help() {
  cat <<'EOF'
PS5 Firmware 13.00 setup.sh Staging & Verification Tool

Options:
  -t, --target <path>    Target USB mount point or staging folder (default: ./ps5_usb_stage)
  -a, --archive <file>   Local AIO.zip or ps5-1300-usb-stage.zip archive path
  -c, --check            Verify target files and SHA256SUMS.txt without copying
  -n, --dry-run          Preview operations without writing files
  -f, --force            Overwrite existing files without prompting
      --skip-sha         Skip SHA-256 verification
      --auto-fetch       Download latest AIO.zip & SHA256SUMS.txt via GitHub API if missing
      --no-prompt        Run non-interactively
  -h, --help             Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--check)
      MODE="CHECK"
      shift
      ;;
    -n|--dry-run)
      DRY_RUN=1
      shift
      ;;
    -f|--force)
      FORCE_OVERWRITE=1
      shift
      ;;
    --skip-sha)
      SKIP_SHA=1
      shift
      ;;
    --auto-fetch)
      AUTO_FETCH=1
      shift
      ;;
    --no-prompt)
      NO_PROMPT=1
      shift
      ;;
    -t|--target)
      [[ -n "${2:-}" ]] || { echo "[ERROR] Missing value for $1" >&2; exit 1; }
      TARGET_DIR="$2"
      shift 2
      ;;
    -a|--archive)
      [[ -n "${2:-}" ]] || { echo "[ERROR] Missing value for $1" >&2; exit 1; }
      ARCHIVE_PATH="$2"
      shift 2
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *)
      echo "[WARN] Ignoring unrecognized argument: $1" >&2
      shift
      ;;
  esac
done

pause_if_interactive() {
  if [[ "$NO_PROMPT" -eq 0 ]]; then
    read -r -p "Press Enter to continue..." _ || true
  fi
}

detect_first_usb() {
  DETECTED_USB=""
  local os_name
  os_name="$(uname -s 2>/dev/null || echo unknown)"

  if [[ "$os_name" == "Darwin" ]]; then
    for vol in /Volumes/*; do
      [[ -d "$vol" ]] || continue
      if [[ "$vol" != "/Volumes/Macintosh HD" && "$vol" != "/Volumes/Macintosh HD - Data" ]]; then
        if diskutil info "$vol" 2>/dev/null | grep -qiE "Removable Media:\s*Yes|Protocol:\s*USB|External:\s*Yes"; then
          DETECTED_USB="$vol"
          return 0
        fi
      fi
    done
  elif [[ "$os_name" == "Linux" ]]; then
    if command -v lsblk >/dev/null 2>&1 && command -v findmnt >/dev/null 2>&1; then
      while IFS= read -r dev_name; do
        [[ -z "$dev_name" ]] && continue
        local mp
        mp="$(findmnt -rn -S "/dev/${dev_name}" -o TARGET 2>/dev/null | head -n 1 || true)"
        if [[ -n "$mp" && -d "$mp" && "$mp" != "/" && "$mp" != "/boot"* ]]; then
          DETECTED_USB="$mp"
          return 0
        fi
      done < <(lsblk -dn -o NAME,RM,TRAN 2>/dev/null | awk '$2 == "1" || $3 == "usb" {print $1}')
    fi

    local user_name="${USER:-}"
    if [[ -n "$user_name" ]]; then
      for base_dir in "/media/${user_name}" "/run/media/${user_name}"; do
        if [[ -d "$base_dir" ]]; then
          for mp in "$base_dir"/*; do
            if [[ -d "$mp" ]]; then
              DETECTED_USB="$mp"
              return 0
            fi
          done
        fi
      done
    fi
  fi

  return 1
}

get_sha256_cmd() {
  if command -v sha256sum >/dev/null 2>&1; then
    echo "sha256sum"
  elif command -v shasum >/dev/null 2>&1; then
    echo "shasum -a 256"
  else
    echo ""
  fi
}

verify_sha256_manifest() {
  local sums_file="./SHA256SUMS.txt"
  [[ -f "$sums_file" ]] || return 0
  [[ "$SKIP_SHA" -eq 0 ]] || {
    echo "[INFO] Skipping SHA-256 verification (--skip-sha enabled)."
    return 0
  }

  local sha_cmd
  sha_cmd="$(get_sha256_cmd)"
  if [[ -z "$sha_cmd" ]]; then
    echo "[WARN] Neither sha256sum nor shasum found; skipping SHA-256 verification." >&2
    return 0
  fi

  echo "[INFO] Verifying SHA-256 checksums against ${sums_file}..."
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "${line// }" || "$line" == \#* ]] && continue
    local expected rel_path full_path actual
    expected="$(awk '{print $1}' <<<"$line" | tr '[:upper:]' '[:lower:]')"
    rel_path="$(sed -E 's/^[0-9a-fA-F]{64}[[:space:]]+\*//' <<<"$line")"
    full_path="./${rel_path#./}"
    if [[ -f "$full_path" ]]; then
      actual="$(eval "$sha_cmd" ""$full_path"" | awk '{print $1}' | tr '[:upper:]' '[:lower:]')"
      if [[ "$actual" != "$expected" ]]; then
        echo "[ERROR] SHA-256 mismatch for ${rel_path}" >&2
        return 1
      fi
    fi
  done < "$sums_file"

  echo "[OK] Checksum verification passed."
}

run_check() {
  echo "============================================================================"
  echo "  Verifying Target Layout: ${TARGET_DIR}"
  echo "============================================================================"

  local missing=0
  local req_files=(
    "ps5_autoloader/autoload.txt"
    "kstuff.elf"
    "OnionHEN.elf"
    "shadowmountplus.elf"
    "nanodns.elf"
    "pldmgr.elf"
    "webkit-autoloader-installer.elf"
    "ps5upload.elf"
    "dumpforge.elf"
    "garlic-savemgr.elf"
    "patch-bundle-loader-prospero.elf"
    "neo-manager.elf"
  )

  for rel in "${req_files[@]}"; do
    if [[ -e "${TARGET_DIR}/${rel}" ]]; then
      echo "  [OK]   ${rel}"
    else
      echo "  [MISS] ${rel}"
      missing=$((missing + 1))
    fi
  done

  if [[ -f "${TARGET_DIR}/ps5_autoloader/autoload.txt" ]]; then
    if ! grep -qi "patch-bundle-loader-prospero.elf" "${TARGET_DIR}/ps5_autoloader/autoload.txt"; then
      echo "  [WARN] patch-bundle-loader-prospero.elf missing from autoload.txt"
    fi
    if ! grep -qi "neo-manager.elf" "${TARGET_DIR}/ps5_autoloader/autoload.txt"; then
      echo "  [WARN] neo-manager.elf missing from autoload.txt"
    fi
  fi

  echo "============================================================================"
  if [[ "$missing" -eq 0 ]]; then
    echo "[SUCCESS] All required PS5 FW 13.00 staging files are present in ${TARGET_DIR}."
  else
    echo "[WARN] ${missing} expected item(s) missing in ${TARGET_DIR}."
  fi
}

run_stage() {
  echo "[INFO] Preparing staging directory and target: ${TARGET_DIR}"

  if [[ -z "$ARCHIVE_PATH" ]]; then
    if [[ -f "./AIO.zip" ]]; then
      ARCHIVE_PATH="./AIO.zip"
    elif [[ -f "./ps5-1300-usb-stage.zip" ]]; then
      ARCHIVE_PATH="./ps5-1300-usb-stage.zip"
    fi
  fi

  if [[ -z "$ARCHIVE_PATH" && "$AUTO_FETCH" -eq 1 ]]; then
    echo "[INFO] Auto-fetching latest AIO.zip and SHA256SUMS.txt from GitHub releases..."
    if [[ "$DRY_RUN" -eq 0 ]]; then
      command -v curl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || {
        echo "[ERROR] curl and jq are required for --auto-fetch." >&2
        pause_if_interactive
        return 1
      }
      local rel_json aio_url sha_url
      rel_json="$(curl -fsSL -H "Accept: application/vnd.github+json"         "https://api.github.com/repos/${REPO_SLUG}/releases/latest")"
      aio_url="$(printf '%s' "$rel_json" | jq -r '.assets[]? | select(.name == "AIO.zip") | .browser_download_url' | head -n 1)"
      sha_url="$(printf '%s' "$rel_json" | jq -r '.assets[]? | select(.name == "SHA256SUMS.txt") | .browser_download_url' | head -n 1)"
      [[ -n "$aio_url" ]] || {
        echo "[ERROR] AIO.zip asset not found in latest release." >&2
        pause_if_interactive
        return 1
      }
      curl -fsSL "$aio_url" -o "./AIO.zip"
      if [[ -n "$sha_url" ]]; then
        curl -fsSL "$sha_url" -o "./SHA256SUMS.txt" || true
      fi
      ARCHIVE_PATH="./AIO.zip"
    else
      echo "[DRY-RUN] Would download latest AIO.zip and SHA256SUMS.txt."
    fi
  fi

  if [[ -z "$ARCHIVE_PATH" ]]; then
    echo "[ERROR] No archive found. Place AIO.zip or ps5-1300-usb-stage.zip here or pass -a <archive>." >&2
    pause_if_interactive
    return 1
  fi

  if [[ ! -f "$ARCHIVE_PATH" ]]; then
    echo "[ERROR] Archive does not exist: ${ARCHIVE_PATH}" >&2
    pause_if_interactive
    return 1
  fi

  if ! verify_sha256_manifest; then
    pause_if_interactive
    return 1
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[DRY-RUN] Would extract '${ARCHIVE_PATH}', write LF autoload.txt (including patch-bundle-loader-prospero.elf and neo-manager.elf), and sync to '${TARGET_DIR}'."
    run_check
    return 0
  fi

  command -v unzip >/dev/null 2>&1 || {
    echo "[ERROR] unzip is required to extract archives." >&2
    pause_if_interactive
    return 1
  }

  local work_stage
  work_stage="$(mktemp -d "${TMPDIR:-/tmp}/ps5_1300_stage.XXXXXX")"

  mkdir -p "${work_stage}/ps5_autoloader" "${work_stage}/homebrew/PPSA99000"
  echo "[INFO] Extracting ${ARCHIVE_PATH}..."
  if ! unzip -qo "$ARCHIVE_PATH" -d "$work_stage"; then
    rm -rf "$work_stage"
    echo "[ERROR] Failed to extract archive: ${ARCHIVE_PATH}" >&2
    pause_if_interactive
    return 1
  fi

  if [[ -f "./templates/autoload.txt" ]]; then
    cp -f "./templates/autoload.txt" "${work_stage}/ps5_autoloader/autoload.txt"
  elif [[ ! -f "${work_stage}/ps5_autoloader/autoload.txt" ]]; then
    cat <<'EOF' > "${work_stage}/ps5_autoloader/autoload.txt"
kstuff.elf
OnionHEN.elf
shadowmountplus.elf
nanodns.elf
pldmgr.elf
webkit-autoloader-installer.elf
ps5upload.elf
dumpforge.elf
garlic-savemgr.elf
patch-bundle-loader-prospero.elf
neo-manager.elf
EOF
  fi

  if [[ -f "./templates/shadowmount_config.ini" ]]; then
    cp -f "./templates/shadowmount_config.ini" "${work_stage}/shadowmount_config.ini"
  fi

  # Normalize autoload.txt to LF line endings
  if [[ -f "${work_stage}/ps5_autoloader/autoload.txt" ]]; then
    tr -d '
' < "${work_stage}/ps5_autoloader/autoload.txt" > "${work_stage}/ps5_autoloader/autoload.txt.lf"
    mv -f "${work_stage}/ps5_autoloader/autoload.txt.lf" "${work_stage}/ps5_autoloader/autoload.txt"
  fi

  mkdir -p "$TARGET_DIR"
  if command -v rsync >/dev/null 2>&1; then
    if [[ "$FORCE_OVERWRITE" -eq 1 ]]; then
      rsync -a --delete-excluded "${work_stage}/" "${TARGET_DIR}/"
    else
      rsync -a --ignore-existing "${work_stage}/" "${TARGET_DIR}/"
    fi
  else
    if [[ "$FORCE_OVERWRITE" -eq 1 ]]; then
      cp -rf "${work_stage}/." "${TARGET_DIR}/"
    else
      cp -rn "${work_stage}/." "${TARGET_DIR}/" 2>/dev/null || true
    fi
  fi

  rm -rf "$work_stage"
  echo "[OK] Staged bundle to ${TARGET_DIR}."
  run_check
}

if [[ "$NO_PROMPT" -eq 1 ]]; then
  if [[ "$MODE" == "CHECK" ]]; then
    run_check
  else
    run_stage
  fi
  exit 0
fi

while true; do
  clear 2>/dev/null || true
  cat <<EOF
============================================================================
  PS5 Firmware 13.00 Bundle - Unified Staging & Control Center (setup.sh)
============================================================================
  Target      : ${TARGET_DIR}
  Archive     : ${ARCHIVE_PATH:-<auto-detect>}
  Action Mode : ${MODE}
  Toggles     : Force=${FORCE_OVERWRITE} | DryRun=${DRY_RUN} | SkipSHA=${SKIP_SHA} | AutoFetch=${AUTO_FETCH}
============================================================================
  [P1] One-Key USB Prep + Verify (First Removable USB Drive)
  [P2] One-Key Local Folder Stage (./ps5_usb_stage)
  [1]  Run Selected Action Now
  [2]  Set Target Path
  [3]  Set Archive Path (AIO.zip / ps5-1300-usb-stage.zip)
  [4]  Toggle Force Overwrite (${FORCE_OVERWRITE})
  [5]  Toggle Dry-Run (${DRY_RUN})
  [6]  Toggle Skip SHA-256 (${SKIP_SHA})
  [7]  Toggle Auto-Fetch Latest Release (${AUTO_FETCH})
  [8]  Verify Only (-c Check Mode)
  [Q]  Quit
============================================================================
EOF
  read -r -p "Select an option: " choice || exit 0
  case "${choice^^}" in
    P1)
      if detect_first_usb; then
        TARGET_DIR="$DETECTED_USB"
        MODE="STAGE"
        run_stage || true
      else
        echo "[ERROR] No removable USB drive detected."
      fi
      pause_if_interactive
      ;;
    P2)
      TARGET_DIR="./ps5_usb_stage"
      MODE="STAGE"
      run_stage || true
      pause_if_interactive
      ;;
    1)
      if [[ "$MODE" == "CHECK" ]]; then
        run_check || true
      else
        run_stage || true
      fi
      pause_if_interactive
      ;;
    2)
      read -r -p "Enter target path (e.g. /media/usb or ./ps5_usb_stage): " new_target || true
      [[ -n "${new_target:-}" ]] && TARGET_DIR="$new_target"
      ;;
    3)
      read -r -p "Enter archive path (e.g. ./AIO.zip): " new_archive || true
      ARCHIVE_PATH="${new_archive:-}"
      ;;
    4)
      FORCE_OVERWRITE=$(( 1 - FORCE_OVERWRITE ))
      ;;
    5)
      DRY_RUN=$(( 1 - DRY_RUN ))
      ;;
    6)
      SKIP_SHA=$(( 1 - SKIP_SHA ))
      ;;
    7)
      AUTO_FETCH=$(( 1 - AUTO_FETCH ))
      ;;
    8)
      MODE="CHECK"
      run_check || true
      pause_if_interactive
      ;;
    Q)
      exit 0
      ;;
  esac
done
