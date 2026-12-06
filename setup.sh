#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

SCRIPT_NAME="$(basename "$0")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

TARGET_DIR=""
ARCHIVE_SOURCE=""
BUNDLE_REPO="${PS5_BUNDLE_REPO:-${GITHUB_REPOSITORY:-thaunknownartist/ps5-1300-holy-grail}}"
AUTO_FETCH=1
REQUIRE_ARCHIVE=0
CHECK_ONLY=0
NO_SHA=0
FORCE=0
DRY_RUN=0
VERBOSE=0
WORK_TMP=""

cleanup() {
  if [[ -n "${WORK_TMP:-}" && -d "${WORK_TMP:-}" ]]; then
    rm -rf "$WORK_TMP"
  fi
}
trap cleanup EXIT

die() {
  printf '[%s] ERROR: %s\n' "$SCRIPT_NAME" "$*" >&2
  exit 1
}

warn() {
  printf '[%s] WARNING: %s\n' "$SCRIPT_NAME" "$*" >&2
}

info() {
  printf '[%s] %s\n' "$SCRIPT_NAME" "$*" >&2
}

log_debug() {
  if [[ "$VERBOSE" -eq 1 ]]; then
    printf '[%s] DEBUG: %s\n' "$SCRIPT_NAME" "$*" >&2
  fi
}

usage() {
  cat <<'EOF'
Usage: setup.sh [OPTIONS] [TARGET_DIR]

Stages and verifies a PS5 Firmware 13.00 USB or staging directory from a
local archive, a direct archive URL, or a GitHub release bundle.

Options:
  -t, --target DIR        Target directory (default: ./ps5_usb_stage)
  -a, --archive SRC       Local zip path or HTTP(S) URL (or PS5_BUNDLE_ARCHIVE)
      --auto-fetch        Enable release download when no local zip is found (enabled by default)
      --no-auto-fetch     Disable automatic remote release downloads
      --require-archive   Exit non-zero if no valid archive is found or downloaded
      --repo OWNER/REPO   GitHub repository slug (default: thaunknownartist/ps5-1300-holy-grail)
  -c, --check-only        Verify existing target layout and SHA256SUMS.txt without writing
      --no-sha            Skip SHA-256 verification
  -f, --force             Overwrite existing files in target directory
  -n, --dry-run           Print planned directory/file actions without writing
  -v, --verbose           Print debug diagnostics to stderr
  -h, --help              Display this help text and exit
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -t|--target)
        [[ $# -ge 2 && -n "${2:-}" ]] || die "Missing value for $1"
        TARGET_DIR="$2"
        shift 2
        ;;
      --target=*)
        TARGET_DIR="${1#*=}"
        [[ -n "$TARGET_DIR" ]] || die "Empty value for --target"
        shift
        ;;
      -a|--archive)
        [[ $# -ge 2 && -n "${2:-}" ]] || die "Missing value for $1"
        ARCHIVE_SOURCE="$2"
        shift 2
        ;;
      --archive=*)
        ARCHIVE_SOURCE="${1#*=}"
        [[ -n "$ARCHIVE_SOURCE" ]] || die "Empty value for --archive"
        shift
        ;;
      --auto-fetch)
        AUTO_FETCH=1
        shift
        ;;
      --no-auto-fetch)
        AUTO_FETCH=0
        shift
        ;;
      --require-archive)
        REQUIRE_ARCHIVE=1
        shift
        ;;
      --repo)
        [[ $# -ge 2 && -n "${2:-}" ]] || die "Missing value for $1"
        BUNDLE_REPO="$2"
        shift 2
        ;;
      --repo=*)
        BUNDLE_REPO="${1#*=}"
        [[ -n "$BUNDLE_REPO" ]] || die "Empty value for --repo"
        shift
        ;;
      -c|--check-only)
        CHECK_ONLY=1
        shift
        ;;
      --no-sha)
        NO_SHA=1
        shift
        ;;
      -f|--force)
        FORCE=1
        shift
        ;;
      -n|--dry-run)
        DRY_RUN=1
        shift
        ;;
      -v|--verbose)
        VERBOSE=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      --)
        shift
        while [[ $# -gt 0 ]]; do
          [[ -z "$TARGET_DIR" ]] || die "Unexpected argument: $1"
          TARGET_DIR="$1"
          shift
        done
        break
        ;;
      -*)
        die "Unknown option: $1"
        ;;
      *)
        [[ -z "$TARGET_DIR" ]] || die "Unexpected argument: $1"
        TARGET_DIR="$1"
        shift
        ;;
    esac
  done

  if [[ -z "$ARCHIVE_SOURCE" && -n "${PS5_BUNDLE_ARCHIVE:-}" ]]; then
    ARCHIVE_SOURCE="$PS5_BUNDLE_ARCHIVE"
    log_debug "Using PS5_BUNDLE_ARCHIVE=$ARCHIVE_SOURCE"
  fi
}

is_valid_zip() {
  local zip_file="$1"
  [[ -f "$zip_file" && -s "$zip_file" ]] || return 1
  if command -v unzip >/dev/null 2>&1; then
    unzip -tq "$zip_file" >/dev/null 2>&1
    return $?
  fi
  local magic
  magic="$(head -c 4 "$zip_file" | od -An -tx1 | tr -d ' \n')"
  [[ "$magic" == "504b0304" ]]
}

fetch_url() {
  local url="$1"
  local dest_file="$2"
  local err_file="${dest_file}.err"
  local status=0

  if command -v curl >/dev/null 2>&1; then
    if ! curl -fsSL --connect-timeout 15 --max-time 120 --retry 2 --retry-delay 1 \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      -A "ps5-1300-setup/6.0" \
      "$url" -o "$dest_file" 2>"$err_file"
    then
      status=$?
      warn "Download failed (curl exit $status) for $url: $(tr '\n' ' ' < "$err_file" 2>/dev/null || true)"
      rm -f "$dest_file" "$err_file"
      return 1
    fi
    rm -f "$err_file"
    [[ -s "$dest_file" ]] || {
      warn "Downloaded empty response from $url"
      rm -f "$dest_file"
      return 1
    }
    return 0
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -q --timeout=30 --tries=2 --header="Accept: application/vnd.github+json" \
      --user-agent="ps5-1300-setup/6.0" -O "$dest_file" "$url" 2>"$err_file"
    then
      status=$?
      warn "Download failed (wget exit $status) for $url: $(tr '\n' ' ' < "$err_file" 2>/dev/null || true)"
      rm -f "$dest_file" "$err_file"
      return 1
    fi
    rm -f "$err_file"
    [[ -s "$dest_file" ]] || {
      warn "Downloaded empty response from $url"
      rm -f "$dest_file"
      return 1
    }
    return 0
  fi

  warn "Neither curl nor wget is installed; cannot download $url"
  return 1
}

extract_zip_urls_from_json() {
  local json_text="$1"
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$json_text" | jq -r '
      (if type == "array" then . else [.] end)
      | map(.assets // [])
      | flatten
      | map(select(.browser_download_url != null and (.browser_download_url | test("\.zip$"; "i"))))
      | sort_by(
          if (.name // "") == "AIO.zip" then 0
          elif (.name // "") == "ps5-1300-usb-stage.zip" then 1
          elif ((.name // "") | test("1300|aio|stage"; "i")) then 2
          else 3
          end
        )
      | .[].browser_download_url
    ' 2>/dev/null || true
  else
    printf '%s' "$json_text" | grep -oE 'https://[^"[:space:]]+\.zip' | awk '!seen[$0]++' || true
  fi
}

download_release_archive() {
  local tmp_dir="$1"
  local candidate_zip="${tmp_dir}/fetched_bundle.zip"

  if [[ -n "${PS5_BUNDLE_URL:-}" ]]; then
    info "Downloading from PS5_BUNDLE_URL: $PS5_BUNDLE_URL"
    if fetch_url "$PS5_BUNDLE_URL" "$candidate_zip" && is_valid_zip "$candidate_zip"; then
      info "Verified downloaded archive: $PS5_BUNDLE_URL"
      printf '%s\n' "$candidate_zip"
      return 0
    fi
    rm -f "$candidate_zip"
  fi

  [[ -n "$BUNDLE_REPO" ]] || return 1

  info "Querying GitHub releases for ${BUNDLE_REPO}..."
  local api_latest="https://api.github.com/repos/${BUNDLE_REPO}/releases/latest"
  local api_releases="https://api.github.com/repos/${BUNDLE_REPO}/releases?per_page=10"
  local release_payload=""
  local url=""

  if fetch_url "$api_latest" "${tmp_dir}/release_latest.json"; then
    release_payload="$(cat "${tmp_dir}/release_latest.json")"
    while IFS= read -r url; do
      [[ -n "$url" ]] || continue
      : > "$candidate_zip"
      info "Trying release asset: $url"
      if fetch_url "$url" "$candidate_zip" && is_valid_zip "$candidate_zip"; then
        info "Verified downloaded archive: $url"
        printf '%s\n' "$candidate_zip"
        return 0
      fi
    done < <(extract_zip_urls_from_json "$release_payload")
  fi

  if fetch_url "$api_releases" "${tmp_dir}/release_list.json"; then
    release_payload="$(cat "${tmp_dir}/release_list.json")"
    while IFS= read -r url; do
      [[ -n "$url" ]] || continue
      : > "$candidate_zip"
      info "Trying release asset: $url"
      if fetch_url "$url" "$candidate_zip" && is_valid_zip "$candidate_zip"; then
        info "Verified downloaded archive: $url"
        printf '%s\n' "$candidate_zip"
        return 0
      fi
    done < <(extract_zip_urls_from_json "$release_payload")
  fi

  local direct_url
  for direct_url in \
    "https://github.com/${BUNDLE_REPO}/releases/latest/download/AIO.zip" \
    "https://github.com/${BUNDLE_REPO}/releases/latest/download/ps5-1300-usb-stage.zip"
  do
    : > "$candidate_zip"
    info "Trying direct release URL: $direct_url"
    if fetch_url "$direct_url" "$candidate_zip" && is_valid_zip "$candidate_zip"; then
      info "Verified downloaded archive: $direct_url"
      printf '%s\n' "$candidate_zip"
      return 0
    fi
  done

  rm -f "$candidate_zip"
  warn "No valid zip archive could be downloaded from ${BUNDLE_REPO}."
  return 1
}

resolve_archive() {
  local tmp_dir="$1"

  if [[ -n "$ARCHIVE_SOURCE" ]]; then
    if [[ "$ARCHIVE_SOURCE" =~ ^https?:// ]]; then
      local remote_zip="${tmp_dir}/remote_archive.zip"
      info "Downloading archive: $ARCHIVE_SOURCE"
      fetch_url "$ARCHIVE_SOURCE" "$remote_zip" || die "Download failed for URL: $ARCHIVE_SOURCE"
      is_valid_zip "$remote_zip" || die "Downloaded file failed zip validation: $ARCHIVE_SOURCE"
      printf '%s\n' "$remote_zip"
      return 0
    fi
    [[ -f "$ARCHIVE_SOURCE" ]] || die "Local archive not found: $ARCHIVE_SOURCE"
    is_valid_zip "$ARCHIVE_SOURCE" || die "Local archive failed zip validation: $ARCHIVE_SOURCE"
    printf '%s\n' "$ARCHIVE_SOURCE"
    return 0
  fi

  local parent_dir
  parent_dir="$(cd "${SCRIPT_DIR}/.." 2>/dev/null && pwd || printf '%s' "$SCRIPT_DIR")"

  local -a search_dirs=(
    "$PWD"
    "$SCRIPT_DIR"
    "$parent_dir"
    "${PWD}/bundle_assets"
    "${SCRIPT_DIR}/bundle_assets"
    "${HOME:-/root}/Downloads"
  )

  local -a exact_zips=(
    "AIO.zip"
    "ps5-1300-usb-stage.zip"
  )

  local d name candidate
  for d in "${search_dirs[@]}"; do
    [[ -d "$d" ]] || continue
    for name in "${exact_zips[@]}"; do
      candidate="${d}/${name}"
      if [[ -f "$candidate" ]] && is_valid_zip "$candidate"; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done
  done

  if [[ "$AUTO_FETCH" -eq 1 ]]; then
    download_release_archive "$tmp_dir"
    return $?
  fi

  return 1
}

verify_sha256() {
  local sums_file="$1"
  local base_dir="$2"

  [[ -f "$sums_file" ]] || return 0
  if [[ "$NO_SHA" -eq 1 ]]; then
    warn "Skipping SHA-256 checks (--no-sha)"
    return 0
  fi

  local checked=0
  local missing_targets=0
  local line expected rel actual matched_path

  info "Verifying SHA-256 checksums from $(basename "$sums_file")..."

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" == \#* ]] && continue
    expected="$(printf '%s' "$line" | awk '{print tolower($1)}')"
    [[ "$expected" =~ ^[0-9a-f]{64}$ ]] || continue
    rel="$(printf '%s' "$line" | sed -E 's/^[[:xdigit:]]{64}[[:space:]]+[* ]?//')"
    [[ -n "$rel" ]] || continue

    matched_path=""
    if [[ -f "${base_dir}/${rel}" ]]; then
      matched_path="${base_dir}/${rel}"
    elif [[ -f "${base_dir}/$(basename "$rel")" ]]; then
      matched_path="${base_dir}/$(basename "$rel")"
    else
      local prefix_stripped="${rel#*__}"
      if [[ "$prefix_stripped" != "$rel" && -f "${base_dir}/${prefix_stripped}" ]]; then
        matched_path="${base_dir}/${prefix_stripped}"
      fi
    fi

    if [[ -z "$matched_path" ]]; then
      missing_targets=$((missing_targets + 1))
      log_debug "Checksum entry not present in extracted tree: $rel"
      continue
    fi

    if command -v sha256sum >/dev/null 2>&1; then
      actual="$(sha256sum "$matched_path" | awk '{print tolower($1)}')"
    elif command -v shasum >/dev/null 2>&1; then
      actual="$(shasum -a 256 "$matched_path" | awk '{print tolower($1)}')"
    elif command -v openssl >/dev/null 2>&1; then
      actual="$(openssl dgst -sha256 "$matched_path" | awk '{print tolower($NF)}')"
    else
      warn "No SHA-256 utility available; skipping checksum check."
      return 0
    fi

    [[ "$actual" == "$expected" ]] || die "SHA-256 mismatch for $rel (expected $expected, got $actual)"
    checked=$((checked + 1))
    log_debug "Verified SHA-256 for $matched_path"
  done < "$sums_file"

  if [[ "$checked" -gt 0 ]]; then
    info "Verified ${checked} matching SHA-256 checksum(s) (${missing_targets} archive-only/unextracted entries skipped)."
  elif [[ "$missing_targets" -gt 0 ]]; then
    warn "No extracted files matched $(basename "$sums_file") (${missing_targets} entries not in archive); continuing."
  fi
}

find_payload_root() {
  local extract_dir="$1"
  if [[ -d "${extract_dir}/ps5_autoloader" ]]; then
    printf '%s\n' "$extract_dir"
    return 0
  fi
  local found
  found="$(find "$extract_dir" -maxdepth 3 -type d -name 'ps5_autoloader' 2>/dev/null | head -n 1 || true)"
  if [[ -n "$found" ]]; then
    dirname "$found"
    return 0
  fi
  printf '%s\n' "$extract_dir"
}

stage_file() {
  local src="$1"
  local dst="$2"
  [[ -f "$src" && -s "$src" ]] || return 0

  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[DRY-RUN] cp -f %q %q\n' "$src" "$dst"
    return 0
  fi

  if [[ -f "$dst" && "$FORCE" -eq 0 ]]; then
    warn "Exists (use --force to overwrite): $dst"
    return 0
  fi

  mkdir -p "$(dirname "$dst")"
  cp -f "$src" "$dst"
}

stage_directory() {
  local src_dir="$1"
  local dst_dir="$2"
  [[ -d "$src_dir" ]] || return 0

  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[DRY-RUN] cp -a %q/. %q/\n' "$src_dir" "$dst_dir"
    return 0
  fi

  mkdir -p "$dst_dir"
  cp -a "${src_dir}/." "${dst_dir}/"
}

stage_prefixed_payloads() {
  local extract_dir="$1"
  local autoload_dir="${TARGET_DIR}/ps5_autoloader"
  local f src_match

  while IFS= read -r -d '' src_match; do
    case "$(basename "$src_match")" in
      kstuff-ng__kstuff.elf)
        stage_file "$src_match" "${TARGET_DIR}/kstuff.elf"
        stage_file "$src_match" "${autoload_dir}/kstuff.elf"
        ;;
      onionhen__OnionHEN.elf)
        stage_file "$src_match" "${TARGET_DIR}/OnionHEN.elf"
        stage_file "$src_match" "${autoload_dir}/OnionHEN.elf"
        ;;
      shadowmount-plus__shadowmountplus.elf)
        stage_file "$src_match" "${TARGET_DIR}/shadowmountplus.elf"
        stage_file "$src_match" "${autoload_dir}/shadowmountplus.elf"
        ;;
      nanodns__nanodns.elf)
        stage_file "$src_match" "${TARGET_DIR}/nanodns.elf"
        stage_file "$src_match" "${autoload_dir}/nanodns.elf"
        ;;
      payload-manager__pldmgr*.elf)
        stage_file "$src_match" "${TARGET_DIR}/pldmgr.elf"
        stage_file "$src_match" "${autoload_dir}/pldmgr.elf"
        ;;
      webkit-autoloader__webkit-autoloader-installer*.elf)
        stage_file "$src_match" "${TARGET_DIR}/webkit-autoloader-installer.elf"
        stage_file "$src_match" "${autoload_dir}/webkit-autoloader-installer.elf"
        ;;
      ps5upload__ps5upload*.elf)
        stage_file "$src_match" "${TARGET_DIR}/ps5upload.elf"
        stage_file "$src_match" "${autoload_dir}/ps5upload.elf"
        ;;
      dump-forge__*ps5*.elf)
        stage_file "$src_match" "${TARGET_DIR}/dumpforge.elf"
        stage_file "$src_match" "${autoload_dir}/dumpforge.elf"
        ;;
      garlic-savemgr__garlic-savemgr.elf)
        stage_file "$src_match" "${TARGET_DIR}/garlic-savemgr.elf"
        stage_file "$src_match" "${autoload_dir}/garlic-savemgr.elf"
        ;;
      y2jb-autoloader__download0.dat)
        stage_file "$src_match" "${TARGET_DIR}/download0.dat"
        ;;
    esac
  done < <(find "$extract_dir" -maxdepth 4 -type f \( -name '*__*.elf' -o -name 'y2jb-autoloader__download0.dat' \) -print0 2>/dev/null || true)

  for f in "$extract_dir"/prospero*store*PPSA99000*.zip "$extract_dir"/*PPSA99000*.zip; do
    if [[ -f "$f" && -s "$f" ]] && command -v unzip >/dev/null 2>&1; then
      if [[ "$DRY_RUN" -eq 0 ]]; then
        mkdir -p "${TARGET_DIR}/homebrew/PPSA99000"
        unzip -qo "$f" -d "${TARGET_DIR}/homebrew/PPSA99000" 2>/dev/null || true
      fi
    fi
  done
}

write_autoload_txt() {
  local autoload_dir="${TARGET_DIR}/ps5_autoloader"
  local manifest="${autoload_dir}/autoload.txt"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[DRY-RUN] write %q\n' "$manifest"
    return 0
  fi

  mkdir -p "$autoload_dir"
  if [[ -s "$manifest" && "$FORCE" -eq 0 ]]; then
    return 0
  fi

  : > "$manifest"
  local elf
  for elf in \
    "kstuff.elf" \
    "OnionHEN.elf" \
    "shadowmountplus.elf" \
    "nanodns.elf" \
    "pldmgr.elf" \
    "webkit-autoloader-installer.elf" \
    "ps5upload.elf" \
    "dumpforge.elf" \
    "garlic-savemgr.elf"
  do
    if [[ -s "${autoload_dir}/${elf}" ]]; then
      printf '%s\n' "$elf" >> "$manifest"
    fi
  done
}

verify_layout() {
  local target="$1"
  [[ -d "$target" ]] || die "Target directory does not exist: $target"

  local -a elfs=(
    "kstuff.elf"
    "OnionHEN.elf"
    "shadowmountplus.elf"
    "nanodns.elf"
    "pldmgr.elf"
    "webkit-autoloader-installer.elf"
    "ps5upload.elf"
    "dumpforge.elf"
    "garlic-savemgr.elf"
  )

  local found=0
  local missing=0
  local elf

  echo "=== PS5 Firmware 13.00 Layout Verification: $target ==="
  for elf in "${elfs[@]}"; do
    if [[ -s "${target}/${elf}" || -s "${target}/ps5_autoloader/${elf}" ]]; then
      found=$((found + 1))
      echo "  [OK]   $elf"
    else
      missing=$((missing + 1))
      echo "  [MISS] $elf"
    fi
  done

  if [[ -s "${target}/download0.dat" ]]; then
    echo "  [OK]   download0.dat (Y2JB autoloader)"
  else
    echo "  [INFO] download0.dat not present (optional depending on entry point)"
  fi

  if [[ -d "${target}/homebrew/PPSA99000" ]]; then
    echo "  [OK]   homebrew/PPSA99000 (ProsperoStore)"
  else
    echo "  [INFO] homebrew/PPSA99000 not present"
  fi

  if [[ -s "${target}/ps5_autoloader/autoload.txt" ]]; then
    echo "  [OK]   ps5_autoloader/autoload.txt"
  else
    echo "  [WARN] ps5_autoloader/autoload.txt missing"
  fi

  echo "Summary: ${found}/${#elfs[@]} core/tool ELFs detected (${missing} missing)."
}

main() {
  parse_args "$@"

  if [[ -z "$TARGET_DIR" ]]; then
    TARGET_DIR="${PWD}/ps5_usb_stage"
  fi

  if [[ "$CHECK_ONLY" -eq 1 ]]; then
    verify_sha256 "${TARGET_DIR}/SHA256SUMS.txt" "$TARGET_DIR"
    verify_layout "$TARGET_DIR"
    exit 0
  fi

  WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/ps5_setup.XXXXXX")"

  if [[ "$DRY_RUN" -eq 0 ]]; then
    mkdir -p "$TARGET_DIR" "${TARGET_DIR}/ps5_autoloader" "${TARGET_DIR}/homebrew"
  fi

  local archive_path=""
  if archive_path="$(resolve_archive "$WORK_TMP")"; then
    :
  else
    archive_path=""
  fi

  if [[ -n "$archive_path" ]]; then
    command -v unzip >/dev/null 2>&1 || die "unzip is required to extract archives"
    info "Extracting archive: $archive_path"
    unzip -qo "$archive_path" -d "$WORK_TMP"

    if [[ -f "${WORK_TMP}/SHA256SUMS.txt" ]]; then
      verify_sha256 "${WORK_TMP}/SHA256SUMS.txt" "$WORK_TMP"
    elif [[ -f "$(dirname "$archive_path")/SHA256SUMS.txt" ]]; then
      verify_sha256 "$(dirname "$archive_path")/SHA256SUMS.txt" "$(dirname "$archive_path")"
    fi

    local payload_root
    payload_root="$(find_payload_root "$WORK_TMP")"

    local f
    for f in \
      "README_BUNDLE.txt" \
      "RELEASE_NOTES.md" \
      "SHA256SUMS.txt" \
      "shadowmount_config.ini" \
      "download0.dat" \
      "kstuff.elf" \
      "OnionHEN.elf" \
      "shadowmountplus.elf" \
      "nanodns.elf" \
      "pldmgr.elf" \
      "webkit-autoloader-installer.elf" \
      "ps5upload.elf" \
      "dumpforge.elf" \
      "garlic-savemgr.elf"
    do
      if [[ -f "${payload_root}/${f}" ]]; then
        stage_file "${payload_root}/${f}" "${TARGET_DIR}/${f}"
      elif [[ -f "${payload_root}/ps5_autoloader/${f}" ]]; then
        stage_file "${payload_root}/ps5_autoloader/${f}" "${TARGET_DIR}/${f}"
      fi
    done

    for f in \
      "autoload.txt" \
      "kstuff.elf" \
      "OnionHEN.elf" \
      "shadowmountplus.elf" \
      "nanodns.elf" \
      "pldmgr.elf" \
      "webkit-autoloader-installer.elf" \
      "ps5upload.elf" \
      "dumpforge.elf" \
      "garlic-savemgr.elf"
    do
      if [[ -f "${payload_root}/ps5_autoloader/${f}" ]]; then
        stage_file "${payload_root}/ps5_autoloader/${f}" "${TARGET_DIR}/ps5_autoloader/${f}"
      elif [[ "$f" != "autoload.txt" && -f "${payload_root}/${f}" ]]; then
        stage_file "${payload_root}/${f}" "${TARGET_DIR}/ps5_autoloader/${f}"
      fi
    done

    stage_prefixed_payloads "$WORK_TMP"

    if [[ -d "${payload_root}/homebrew" ]]; then
      stage_directory "${payload_root}/homebrew" "${TARGET_DIR}/homebrew"
    fi
  else
    if [[ "$REQUIRE_ARCHIVE" -eq 1 ]]; then
      die "No valid archive found or downloaded (--require-archive)."
    fi
    warn "No archive found or downloaded; verifying existing target layout without staging new payloads."
  fi

  write_autoload_txt
  verify_layout "$TARGET_DIR"
  info "Done."
}

main "$@"
