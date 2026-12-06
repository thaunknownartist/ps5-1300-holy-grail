#!/usr/bin/env bash
set -euo pipefail

# PS5 Firmware 13.00 AIO Bundle - Staging & USB Utility (Linux / macOS)
# Repository: thaunknownartist/ps5-1300-holy-grail

DEFAULT_REPO="thaunknownartist/ps5-1300-holy-grail"
REPO="${PS5_BUNDLE_REPO:-$DEFAULT_REPO}"
TARGET_DIR="./ps5_usb_stage"
ARCHIVE_PATH=""
AUTO_FETCH=1
DRY_RUN=0
FORCE=0
SKIP_SHA=0
VERIFY_ONLY=0
NO_PROMPT=0
LIST_ONLY=0
USB_SCAN=0

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_DIM=$'\033[2m'
    C_RED=$'\033[31m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'
    C_CYAN=$'\033[36m'
else
    C_RESET=""
    C_BOLD=""
    C_DIM=""
    C_RED=""
    C_GREEN=""
    C_YELLOW=""
    C_BLUE=""
    C_CYAN=""
fi

log_info()   { printf '%b[INFO]%b %s\n' "${C_CYAN}${C_BOLD}" "${C_RESET}" "$*"; }
log_ok()     { printf '%b[OK]%b   %s\n' "${C_GREEN}${C_BOLD}" "${C_RESET}" "$*"; }
log_warn()   { printf '%b[WARN]%b %s\n' "${C_YELLOW}${C_BOLD}" "${C_RESET}" "$*" >&2; }
log_error()  { printf '%b[ERR]%b  %s\n' "${C_RED}${C_BOLD}" "${C_RESET}" "$*" >&2; }
log_dryrun() { printf '%b[DRY]%b  %s\n' "${C_BLUE}${C_BOLD}" "${C_RESET}" "$*"; }

print_banner() {
    if [[ "$NO_PROMPT" -eq 1 ]]; then
        return 0
    fi
    printf '%b' "${C_CYAN}${C_BOLD}"
    cat <<'BANNER'
======================================================================
  PS5 Firmware 13.00 AIO Bundle — USB & Staging Utility (Linux/macOS)
======================================================================
BANNER
    printf '%b' "${C_RESET}"
}

format_bytes() {
    local bytes="${1:-0}"
    if ! [[ "$bytes" =~ ^[0-9]+$ ]]; then
        bytes=0
    fi
    if command -v numfmt >/dev/null 2>&1; then
        numfmt --to=iec-i --suffix=B "$bytes" 2>/dev/null || printf '%s B' "$bytes"
    elif [[ "$bytes" -ge 1048576 ]]; then
        awk -v b="$bytes" 'BEGIN { printf "%.2f MiB", b / 1048576 }'
    elif [[ "$bytes" -ge 1024 ]]; then
        awk -v b="$bytes" 'BEGIN { printf "%.1f KiB", b / 1024 }'
    else
        printf '%s B' "$bytes"
    fi
}

get_file_size() {
    local file_path="$1"
    local sz=0
    if [[ -f "$file_path" ]] && command -v stat >/dev/null 2>&1; then
        sz="$(stat -c '%s' "$file_path" 2>/dev/null || stat -f '%z' "$file_path" 2>/dev/null || echo 0)"
    fi
    if [[ "$sz" =~ ^[0-9]+$ ]]; then
        printf '%s' "$sz"
    else
        printf '0'
    fi
}

get_dir_size() {
    local dir_path="$1"
    local total=0
    if [[ -d "$dir_path" ]]; then
        while IFS= read -r -d '' f; do
            local fs
            fs="$(get_file_size "$f")"
            total=$((total + fs))
        done < <(find "$dir_path" -type f -print0 2>/dev/null || true)
    fi
    printf '%s' "$total"
}

get_avail_bytes() {
    local check_path="$1"
    local probe="$check_path"
    while [[ ! -e "$probe" && "$probe" != "/" ]]; do
        probe="$(dirname "$probe")"
    done
    if command -v df >/dev/null 2>&1; then
        local avail_kb
        avail_kb="$(df -k "$probe" 2>/dev/null | awk 'NR==2 {print $4}' || true)"
        if [[ "$avail_kb" =~ ^[0-9]+$ ]]; then
            printf '%s' "$((avail_kb * 1024))"
            return 0
        fi
    fi
    printf '0'
}

is_removable_mount() {
    local path_to_check="$1"
    local parent_dir base_name resolved
    parent_dir="$(cd "$(dirname "$path_to_check")" 2>/dev/null && pwd || dirname "$path_to_check")"
    base_name="$(basename "$path_to_check")"
    resolved="${parent_dir}/${base_name}"

    case "$resolved" in
        /media/*|/run/media/*|/mnt/*|/Volumes/*)
            return 0
            ;;
    esac

    if command -v lsblk >/dev/null 2>&1; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            local rm_flag mp
            rm_flag="$(printf '%s' "$line" | awk '{print $1}')"
            mp="$(printf '%s' "$line" | awk '{$1=""; sub(/^[[:space:]]+/, ""); print}')"
            if [[ "$rm_flag" == "1" && -n "$mp" ]]; then
                if [[ "$resolved" == "$mp" || "$resolved" == "$mp"/* ]]; then
                    return 0
                fi
            fi
        done < <(lsblk -rno RM,MOUNTPOINT 2>/dev/null || true)
    fi
    return 1
}

check_target_capacity() {
    local dest="$1"
    local needed_bytes="$2"
    if ! [[ "$needed_bytes" =~ ^[0-9]+$ ]] || [[ "$needed_bytes" -le 0 ]]; then
        return 0
    fi
    local avail_bytes
    avail_bytes="$(get_avail_bytes "$dest")"
    if [[ "$avail_bytes" -gt 0 && "$avail_bytes" -lt "$needed_bytes" ]]; then
        log_error "Insufficient free space at target '$dest': need $(format_bytes "$needed_bytes"), only $(format_bytes "$avail_bytes") available."
        return 1
    fi
    return 0
}

confirm_usb_write() {
    local dest="$1"
    local needed_bytes="${2:-0}"
    if ! is_removable_mount "$dest"; then
        return 0
    fi
    local avail_bytes
    avail_bytes="$(get_avail_bytes "$dest")"
    log_warn "Target '$dest' is a removable/USB mount (free: $(format_bytes "$avail_bytes"), needed: $(format_bytes "$needed_bytes"))."
    if [[ "$DRY_RUN" -eq 1 || "$FORCE" -eq 1 || "$NO_PROMPT" -eq 1 || ! -t 0 ]]; then
        return 0
    fi
    printf 'Write PS5 FW 13.00 bundle files to removable target [%s]? [y/N]: ' "$dest"
    local ans=""
    IFS= read -r ans || true
    case "$ans" in
        [yY]|[yY][eE][sS])
            return 0
            ;;
        *)
            log_warn "Aborted write to removable target: $dest"
            return 1
            ;;
    esac
}

discover_usb_mounts() {
    local found_mounts=()
    local os_name
    os_name="$(uname -s 2>/dev/null || echo Unknown)"

    if [[ "$os_name" == "Linux" ]]; then
        if command -v lsblk >/dev/null 2>&1; then
            while IFS= read -r line; do
                [[ -z "$line" ]] && continue
                local rm_flag mountpoint fstype
                rm_flag="$(printf '%s' "$line" | awk '{print $1}')"
                fstype="$(printf '%s' "$line" | awk '{print $2}')"
                mountpoint="$(printf '%s' "$line" | awk '{$1=""; $2=""; sub(/^[[:space:]]+/, ""); print}')"
                if [[ "$rm_flag" == "1" && -n "$mountpoint" && -d "$mountpoint" ]]; then
                    found_mounts+=("${mountpoint}|${fstype:-unknown}")
                fi
            done < <(lsblk -rno RM,FSTYPE,MOUNTPOINT 2>/dev/null || true)
        fi
        for base in "/media" "/run/media" "/mnt"; do
            if [[ -d "$base" ]]; then
                while IFS= read -r candidate; do
                    [[ -z "$candidate" || ! -d "$candidate" ]] && continue
                    if ! printf '%s\n' "${found_mounts[@]:-}" | grep -q "^${candidate}|"; then
                        local fs="dir"
                        if command -v df >/dev/null 2>&1; then
                            fs="$(df -T "$candidate" 2>/dev/null | awk 'NR==2 {print $2}' || echo dir)"
                        fi
                        found_mounts+=("${candidate}|${fs}")
                    fi
                done < <(find "$base" -maxdepth 2 -mindepth 1 2>/dev/null | sort || true)
            fi
        done
    elif [[ "$os_name" == "Darwin" ]]; then
        if [[ -d "/Volumes" ]]; then
            while IFS= read -r vol; do
                [[ -z "$vol" || ! -d "$vol" ]] && continue
                local vol_name
                vol_name="$(basename "$vol")"
                if [[ "$vol_name" == "Macintosh HD" || "$vol_name" == "Macintosh HD - Data" ]]; then
                    continue
                fi
                local fs="apfs/exfat"
                if command -v diskutil >/dev/null 2>&1; then
                    fs="$(diskutil info "$vol" 2>/dev/null | awk -F': *' '/File System Personality|Type \(Bundle\)/ {print $2; exit}' || echo volume)"
                fi
                found_mounts+=("${vol}|${fs:-volume}")
            done < <(find /Volumes -maxdepth 1 -mindepth 1 2>/dev/null | sort || true)
        fi
    fi

    if [[ "${#found_mounts[@]}" -gt 0 ]]; then
        printf '%s\n' "${found_mounts[@]}"
    fi
}

run_usb_scan_and_select() {
    local interactive="${1:-0}"
    log_info "Scanning system for connected removable USB drives / volumes..."
    local entries=()
    while IFS= read -r entry; do
        [[ -n "$entry" ]] && entries+=("$entry")
    done < <(discover_usb_mounts)

    if [[ "${#entries[@]}" -eq 0 ]]; then
        log_warn "No removable USB drives or external volumes detected."
        return 1
    fi

    printf '\n%bDetected USB / External Mounts:%b\n' "${C_BOLD}" "${C_RESET}"
    local idx=1
    for entry in "${entries[@]}"; do
        local mpath="${entry%%|*}"
        local mfs="${entry##*|}"
        local avail_human="n/a"
        local avail_b
        avail_b="$(get_avail_bytes "$mpath")"
        if [[ "$avail_b" -gt 0 ]]; then
            avail_human="$(format_bytes "$avail_b")"
        fi
        printf '  %b[%d]%b %s  %b(%s, free: %s)%b\n' "${C_BOLD}" "$idx" "${C_RESET}" "$mpath" "${C_DIM}" "$mfs" "$avail_human" "${C_RESET}"
        idx=$((idx + 1))
    done
    printf '\n'

    if [[ "$interactive" -eq 1 && "$NO_PROMPT" -eq 0 && -t 0 ]]; then
        printf 'Select USB drive [1-%d] or press Enter to keep [%s]: ' "${#entries[@]}" "$TARGET_DIR"
        local pick=""
        IFS= read -r pick || true
        if [[ -n "$pick" && "$pick" =~ ^[0-9]+$ && "$pick" -ge 1 && "$pick" -le "${#entries[@]}" ]]; then
            local chosen="${entries[$((pick - 1))]}"
            TARGET_DIR="${chosen%%|*}"
            log_ok "Selected USB target: $TARGET_DIR"
        fi
    else
        local first_chosen="${entries[0]}"
        TARGET_DIR="${first_chosen%%|*}"
        log_ok "Auto-selected first detected USB drive: $TARGET_DIR"
    fi
    return 0
}

print_summary() {
    local mode_label="Stage"
    if [[ "$VERIFY_ONLY" -eq 1 ]]; then
        mode_label="Verify Only"
    elif [[ "$LIST_ONLY" -eq 1 ]]; then
        mode_label="List Archive"
    fi
    if [[ "$USB_SCAN" -eq 1 ]]; then
        mode_label="${mode_label} + USB Scan"
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
        mode_label="${mode_label} (Dry-Run)"
    fi

    local auto_fetch_label="On (default)"
    if [[ "$AUTO_FETCH" -eq 0 ]]; then
        auto_fetch_label="Off"
    fi

    local force_label="No (skip existing)"
    if [[ "$FORCE" -eq 1 ]]; then
        force_label="Yes (overwrite)"
    fi

    local sha_label="Enabled"
    if [[ "$SKIP_SHA" -eq 1 ]]; then
        sha_label="Skipped"
    fi

    local archive_label="${ARCHIVE_PATH:-<local check / auto-fetch>}"

    printf '%b----------------------------------------------------------------------%b\n' "${C_DIM}" "${C_RESET}"
    printf '  %bRepository:%b   %s\n' "${C_BOLD}" "${C_RESET}" "$REPO"
    printf '  %bMode:%b         %s\n' "${C_BOLD}" "${C_RESET}" "$mode_label"
    printf '  %bArchive:%b      %s\n' "${C_BOLD}" "${C_RESET}" "$archive_label"
    printf '  %bTarget:%b       %s\n' "${C_BOLD}" "${C_RESET}" "$TARGET_DIR"
    printf '  %bAuto-Fetch:%b   %s   |   %bForce:%b %s   |   %bSHA-256:%b %s\n' \
        "${C_BOLD}" "${C_RESET}" "$auto_fetch_label" \
        "${C_BOLD}" "${C_RESET}" "$force_label" \
        "${C_BOLD}" "${C_RESET}" "$sha_label"
    printf '%b----------------------------------------------------------------------%b\n' "${C_DIM}" "${C_RESET}"
}

usage() {
    print_banner
    cat <<EOF
Usage: $0 [options]

Options:
  -a, --archive <path>     Path to local AIO.zip or ps5-1300-usb-stage.zip
  -t, --target <path>      Target staging directory or USB mount (default: ./ps5_usb_stage)
  -u, --usb-scan           Scan for connected USB drives/volumes and select target
      --auto-fetch         Enable automatic GitHub release download (enabled by default)
      --no-auto-fetch      Disable automatic GitHub release download (use local archive only)
      --repo <owner/repo>  Override target GitHub repository (default: ${DEFAULT_REPO})
  -c, --verify-only        Verify checksums/layout in target directory without modifying files
  -l, --list-only          List contents of the resolved archive without extracting
  -n, --dry-run            Preview planned operations without writing changes
  -f, --force              Overwrite existing files in target directory
      --skip-sha           Skip SHA-256 checksum verification
      --no-prompt          Run non-interactively (suppresses banner & prompts)
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--archive)
            ARCHIVE_PATH="${2:-}"
            shift 2
            ;;
        -t|--target)
            TARGET_DIR="${2:-}"
            shift 2
            ;;
        -u|--usb-scan)
            USB_SCAN=1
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
        --repo)
            REPO="${2:-}"
            shift 2
            ;;
        -c|--verify-only)
            VERIFY_ONLY=1
            shift
            ;;
        -l|--list-only)
            LIST_ONLY=1
            shift
            ;;
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -f|--force)
            FORCE=1
            shift
            ;;
        --skip-sha)
            SKIP_SHA=1
            shift
            ;;
        --no-prompt)
            NO_PROMPT=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

normalize_autoload() {
    local autoload_file="$1"
    if [[ -f "$autoload_file" ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
            log_dryrun "Would normalize LF line endings on $autoload_file"
        else
            tr -d '\r' < "$autoload_file" > "${autoload_file}.tmp" && mv "${autoload_file}.tmp" "$autoload_file"
            log_ok "Normalized LF line endings: $autoload_file"
        fi
    fi
}

verify_checksums() {
    local sums_file="$1"
    local work_dir="$2"
    if [[ "$SKIP_SHA" -eq 1 ]]; then
        log_warn "Skipping SHA-256 verification (--skip-sha set)"
        return 0
    fi
    if [[ ! -f "$sums_file" ]]; then
        log_warn "SHA256SUMS.txt not found at $sums_file; skipping checksum check"
        return 0
    fi

    local tool_cmd=()
    if command -v sha256sum >/dev/null 2>&1; then
        tool_cmd=(sha256sum -c)
    elif command -v shasum >/dev/null 2>&1; then
        tool_cmd=(shasum -a 256 -c)
    else
        log_warn "Neither sha256sum nor shasum found; skipping checksum verification"
        return 0
    fi

    local sums_base
    sums_base="$(basename "$sums_file")"
    local filtered_sums="${work_dir}/.filtered_${sums_base}.tmp"
    local total_lines=0
    local checked_lines=0
    : > "$filtered_sums"

    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ -z "${line// }" ]] && continue
        total_lines=$((total_lines + 1))
        local hash_part=""
        local rel_path=""
        hash_part="$(printf '%s' "$line" | awk '{print $1}')"
        rel_path="$(printf '%s' "$line" | sed -E 's/^[0-9a-fA-F]{64}[[:space:]]+[* ]?//')"
        if [[ "$hash_part" =~ ^[0-9a-fA-F]{64}$ && -n "$rel_path" && -f "${work_dir}/${rel_path}" ]]; then
            printf '%s\n' "$line" >> "$filtered_sums"
            checked_lines=$((checked_lines + 1))
        fi
    done < "$sums_file"

    if [[ "$checked_lines" -eq 0 ]]; then
        rm -f "$filtered_sums"
        log_warn "No matching files found in $work_dir for entries in $sums_base (total entries: $total_lines); skipping verification"
        return 0
    fi

    local skipped_lines=$((total_lines - checked_lines))
    if [[ "$skipped_lines" -gt 0 ]]; then
        log_info "Verifying $checked_lines present file(s) from $sums_base ($skipped_lines release-only entry/entries not in $work_dir)"
    else
        log_info "Verifying all $checked_lines file(s) from $sums_base"
    fi

    local rc=0
    if ! (cd "$work_dir" && "${tool_cmd[@]}" ".filtered_${sums_base}.tmp"); then
        rc=$?
    fi
    rm -f "$filtered_sums"
    if [[ "$rc" -eq 0 ]]; then
        log_ok "SHA-256 checksum verification passed ($checked_lines file(s))"
    else
        log_error "SHA-256 checksum verification failed (exit code $rc)"
    fi
    return "$rc"
}

auto_fetch_release() {
    local dest_dir="$1"
    if ! command -v curl >/dev/null 2>&1; then
        log_error "curl is required for auto-fetch"
        return 1
    fi

    local api_url="https://api.github.com/repos/${REPO}/releases/latest"
    log_info "Querying latest release from GitHub repository: ${REPO}"

    local release_json
    if ! release_json="$(curl -fsSL -H "Accept: application/vnd.github+json" "$api_url")"; then
        log_warn "Failed to query GitHub releases API for ${REPO} (check network connectivity or GitHub API rate limits)"
        return 1
    fi

    local release_tag=""
    local asset_name=""
    local asset_url=""
    local asset_size=""
    local sums_url=""
    local url=""

    if command -v jq >/dev/null 2>&1; then
        release_tag="$(printf '%s' "$release_json" | jq -r '.tag_name // empty')"
        for candidate in "AIO.zip" "ps5-1300-usb-stage.zip"; do
            url="$(printf '%s' "$release_json" | jq -r --arg name "$candidate" '.assets[]? | select(.name == $name) | .browser_download_url' | head -n 1)"
            if [[ -n "$url" && "$url" != "null" ]]; then
                asset_name="$candidate"
                asset_url="$url"
                asset_size="$(printf '%s' "$release_json" | jq -r --arg name "$candidate" '.assets[]? | select(.name == $name) | .size // empty' | head -n 1)"
                break
            fi
        done
        sums_url="$(printf '%s' "$release_json" | jq -r '.assets[]? | select(.name == "SHA256SUMS.txt") | .browser_download_url' | head -n 1)"
    else
        release_tag="$(printf '%s' "$release_json" | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' | head -n 1 | sed -E 's/.*"([^"]+)"$/\1/' || true)"
        for candidate in "AIO.zip" "ps5-1300-usb-stage.zip"; do
            url="$(printf '%s' "$release_json" | grep -oE "https://[^\"]+/${candidate}" | head -n 1 || true)"
            if [[ -n "$url" ]]; then
                asset_name="$candidate"
                asset_url="$url"
                break
            fi
        done
        sums_url="$(printf '%s' "$release_json" | grep -oE "https://[^\"]+/SHA256SUMS\.txt" | head -n 1 || true)"
    fi

    if [[ -z "$asset_url" ]]; then
        log_warn "No AIO.zip or ps5-1300-usb-stage.zip release asset found in ${REPO}"
        return 1
    fi

    if [[ -n "$release_tag" ]]; then
        log_info "Resolved latest release tag: ${release_tag}"
    fi
    if [[ -n "$asset_size" && "$asset_size" =~ ^[0-9]+$ ]]; then
        log_info "Downloading ${asset_name} ($(format_bytes "$asset_size")) from ${REPO}..."
    else
        log_info "Downloading ${asset_name} from ${REPO}..."
    fi

    mkdir -p "$dest_dir"
    local downloaded_archive="${dest_dir}/${asset_name}"
    local curl_progress=()
    if [[ -t 2 && "$NO_PROMPT" -eq 0 ]]; then
        curl_progress=(--progress-bar)
    else
        curl_progress=(-sS)
    fi
    if ! curl -fSL "${curl_progress[@]}" "$asset_url" -o "$downloaded_archive"; then
        rm -f "$downloaded_archive"
        log_warn "Failed to download ${asset_name} from ${REPO}"
        return 1
    fi

    if [[ -n "$sums_url" && "$sums_url" != "null" ]]; then
        local downloaded_sums="${dest_dir}/SHA256SUMS.txt"
        log_info "Downloading SHA256SUMS.txt..."
        if curl -fsSL "$sums_url" -o "$downloaded_sums"; then
            verify_checksums "$downloaded_sums" "$dest_dir"
        else
            log_warn "Could not download SHA256SUMS.txt; proceeding with archive extraction"
        fi
    fi

    ARCHIVE_PATH="$downloaded_archive"
    log_ok "Auto-fetched archive ready: $ARCHIVE_PATH"
    return 0
}

render_dry_run_preview() {
    local extract_dir="$1"
    local dest_dir="$2"

    log_dryrun "Dry-run preview mode active — no directories created and no files written to: $dest_dir"
    printf '\n%bPlanned Staging Operations (force=%s):%b\n' "${C_BOLD}" "$FORCE" "${C_RESET}"

    local total_entries=0
    local will_copy=0
    local will_skip=0
    local total_bytes=0
    local sample_limit=200
    local shown_entries=0

    while IFS= read -r -d '' src_file; do
        total_entries=$((total_entries + 1))
        local rel_path="${src_file#${extract_dir}/}"
        local dest_file="${dest_dir}/${rel_path}"
        local fsize
        fsize="$(get_file_size "$src_file")"

        if [[ -e "$dest_file" && "$FORCE" -eq 0 ]]; then
            will_skip=$((will_skip + 1))
            if [[ "$shown_entries" -lt "$sample_limit" ]]; then
                printf '  %b[SKIP]%b %s  %b(exists; pass -f to overwrite)%b\n' "${C_YELLOW}" "${C_RESET}" "$rel_path" "${C_DIM}" "${C_RESET}"
                shown_entries=$((shown_entries + 1))
            fi
        elif [[ -e "$dest_file" && "$FORCE" -eq 1 ]]; then
            will_copy=$((will_copy + 1))
            total_bytes=$((total_bytes + fsize))
            if [[ "$shown_entries" -lt "$sample_limit" ]]; then
                printf '  %b[OVERWRITE]%b %s  %b(%s)%b\n' "${C_BLUE}" "${C_RESET}" "$rel_path" "${C_DIM}" "$(format_bytes "$fsize")" "${C_RESET}"
                shown_entries=$((shown_entries + 1))
            fi
        else
            will_copy=$((will_copy + 1))
            total_bytes=$((total_bytes + fsize))
            if [[ "$shown_entries" -lt "$sample_limit" ]]; then
                printf '  %b[CREATE]%b %s  %b(%s)%b\n' "${C_GREEN}" "${C_RESET}" "$rel_path" "${C_DIM}" "$(format_bytes "$fsize")" "${C_RESET}"
                shown_entries=$((shown_entries + 1))
            fi
        fi
    done < <(find "$extract_dir" -type f -print0 | sort -z || true)

    if [[ "$total_entries" -gt "$shown_entries" ]]; then
        printf '  %b... and %d more file(s) not listed individually%b\n' "${C_DIM}" "$((total_entries - shown_entries))" "${C_RESET}"
    fi

    printf '\n%bDry-Run Summary:%b %d file(s) scanned | %d to copy/overwrite (%s) | %d skipped\n' \
        "${C_BOLD}" "${C_RESET}" "$total_entries" "$will_copy" "$(format_bytes "$total_bytes")" "$will_skip"

    local avail_b
    avail_b="$(get_avail_bytes "$dest_dir")"
    if [[ "$avail_b" -gt 0 ]]; then
        log_dryrun "Target available space: $(format_bytes "$avail_b") | Estimated write: $(format_bytes "$total_bytes")"
    fi

    if [[ -f "${extract_dir}/ps5_autoloader/autoload.txt" ]]; then
        log_dryrun "Would normalize LF line endings on ${dest_dir}/ps5_autoloader/autoload.txt"
    fi
}

interactive_menu() {
    if [[ "$NO_PROMPT" -eq 1 || ! -t 0 ]]; then
        return 0
    fi

    while true; do
        print_summary
        local af_state="OFF"
        if [[ "$AUTO_FETCH" -eq 1 ]]; then
            af_state="ON"
        fi
        local force_state="OFF"
        if [[ "$FORCE" -eq 1 ]]; then
            force_state="ON"
        fi
        local dry_state="OFF"
        if [[ "$DRY_RUN" -eq 1 ]]; then
            dry_state="ON"
        fi

        printf '  %b[1]%b Stage release bundle to target (%s)\n' "${C_BOLD}" "${C_RESET}" "$TARGET_DIR"
        printf '  %b[2]%b Scan & select USB drive (--usb-scan)\n' "${C_BOLD}" "${C_RESET}"
        printf '  %b[3]%b Toggle Auto-Fetch from GitHub (%s)\n' "${C_BOLD}" "${C_RESET}" "$af_state"
        printf '  %b[4]%b Toggle Force Overwrite (%s)\n' "${C_BOLD}" "${C_RESET}" "$force_state"
        printf '  %b[5]%b Toggle Dry-Run Preview (%s)\n' "${C_BOLD}" "${C_RESET}" "$dry_state"
        printf '  %b[6]%b Verify existing target directory (%s)\n' "${C_BOLD}" "${C_RESET}" "$TARGET_DIR"
        printf '  %b[7]%b Change target directory manually\n' "${C_BOLD}" "${C_RESET}"
        printf '  %b[q]%b Quit\n' "${C_BOLD}" "${C_RESET}"
        printf '\nSelect an option [1-7, q] (Enter = 1): '
        local choice=""
        IFS= read -r choice || return 1
        choice="${choice:-1}"
        case "$choice" in
            1)
                return 0
                ;;
            2)
                run_usb_scan_and_select 1 || true
                ;;
            3)
                AUTO_FETCH=$((AUTO_FETCH == 1 ? 0 : 1))
                ;;
            4)
                FORCE=$((FORCE == 1 ? 0 : 1))
                ;;
            5)
                DRY_RUN=$((DRY_RUN == 1 ? 0 : 1))
                ;;
            6)
                VERIFY_ONLY=1
                return 0
                ;;
            7)
                printf 'Enter target path [%s]: ' "$TARGET_DIR"
                local new_target=""
                IFS= read -r new_target || true
                if [[ -n "$new_target" ]]; then
                    TARGET_DIR="$new_target"
                fi
                ;;
            q|Q)
                log_info "Exited without making changes."
                exit 0
                ;;
            *)
                log_warn "Invalid selection: $choice"
                ;;
        esac
    done
}

find_local_archive() {
    for candidate in "./AIO.zip" "./ps5-1300-usb-stage.zip"; do
        if [[ -f "$candidate" ]]; then
            printf '%s' "$candidate"
            return 0
        fi
    done
    return 1
}

print_banner

if [[ "$USB_SCAN" -eq 1 ]]; then
    run_usb_scan_and_select 1 || true
fi

if [[ -z "$ARCHIVE_PATH" && "$VERIFY_ONLY" -eq 0 && "$LIST_ONLY" -eq 0 && "$NO_PROMPT" -eq 0 && -t 0 && "$USB_SCAN" -eq 0 ]]; then
    interactive_menu
fi

print_summary

if [[ "$VERIFY_ONLY" -eq 1 ]]; then
    if [[ ! -d "$TARGET_DIR" ]]; then
        log_error "Target directory does not exist: $TARGET_DIR"
        exit 1
    fi
    normalize_autoload "${TARGET_DIR}/ps5_autoloader/autoload.txt"
    if [[ -f "${TARGET_DIR}/SHA256SUMS.txt" ]]; then
        verify_checksums "${TARGET_DIR}/SHA256SUMS.txt" "$TARGET_DIR"
    fi
    log_ok "Verification complete for: ${TARGET_DIR}"
    exit 0
fi

TMP_WORK="$(mktemp -d)"
cleanup() {
    rm -rf "$TMP_WORK"
}
trap cleanup EXIT

if [[ -z "$ARCHIVE_PATH" && "$AUTO_FETCH" -eq 1 ]]; then
    if ! auto_fetch_release "$TMP_WORK"; then
        if local_fb="$(find_local_archive)"; then
            ARCHIVE_PATH="$local_fb"
            log_warn "Falling back to local archive after auto-fetch failure: $ARCHIVE_PATH"
        fi
    fi
fi

if [[ -z "$ARCHIVE_PATH" ]]; then
    if local_fb="$(find_local_archive)"; then
        ARCHIVE_PATH="$local_fb"
    fi
fi

if [[ -z "$ARCHIVE_PATH" || ! -f "$ARCHIVE_PATH" ]]; then
    log_error "No archive found. Place AIO.zip or ps5-1300-usb-stage.zip here, pass -a <archive>, or check network access for auto-fetch."
    exit 1
fi

if ! command -v unzip >/dev/null 2>&1; then
    log_error "unzip is required to extract $ARCHIVE_PATH"
    exit 1
fi

if [[ "$LIST_ONLY" -eq 1 ]]; then
    log_info "Contents of archive: $ARCHIVE_PATH"
    unzip -l "$ARCHIVE_PATH"
    exit 0
fi

EXTRACT_DIR="${TMP_WORK}/extracted"
mkdir -p "$EXTRACT_DIR"
log_info "Extracting archive: $ARCHIVE_PATH"
if ! unzip -q "$ARCHIVE_PATH" -d "$EXTRACT_DIR"; then
    log_error "Failed to extract archive: $ARCHIVE_PATH"
    exit 1
fi

if [[ -f "${EXTRACT_DIR}/SHA256SUMS.txt" ]]; then
    verify_checksums "${EXTRACT_DIR}/SHA256SUMS.txt" "$EXTRACT_DIR"
elif [[ -f "$(dirname "$ARCHIVE_PATH")/SHA256SUMS.txt" ]]; then
    verify_checksums "$(dirname "$ARCHIVE_PATH")/SHA256SUMS.txt" "$(dirname "$ARCHIVE_PATH")"
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
    render_dry_run_preview "$EXTRACT_DIR" "$TARGET_DIR"
    exit 0
fi

extracted_bytes="$(get_dir_size "$EXTRACT_DIR")"
if ! check_target_capacity "$TARGET_DIR" "$extracted_bytes"; then
    exit 1
fi

if ! confirm_usb_write "$TARGET_DIR" "$extracted_bytes"; then
    exit 1
fi

if ! mkdir -p "$TARGET_DIR"; then
    log_error "Failed to create or access target directory: $TARGET_DIR"
    exit 1
fi

if command -v rsync >/dev/null 2>&1; then
    if [[ "$FORCE" -eq 1 ]]; then
        rsync -a "$EXTRACT_DIR/" "$TARGET_DIR/"
    else
        rsync -a --ignore-existing "$EXTRACT_DIR/" "$TARGET_DIR/"
    fi
else
    if [[ "$FORCE" -eq 1 ]]; then
        cp -R "$EXTRACT_DIR/." "$TARGET_DIR/"
    else
        cp -Rn "$EXTRACT_DIR/." "$TARGET_DIR/" 2>/dev/null || cp -R "$EXTRACT_DIR/." "$TARGET_DIR/"
    fi
fi

normalize_autoload "${TARGET_DIR}/ps5_autoloader/autoload.txt"

file_count="$(find "$TARGET_DIR" -type f | wc -l | tr -d ' ')"
log_ok "Staging complete: $TARGET_DIR (${file_count} file(s) present)"
