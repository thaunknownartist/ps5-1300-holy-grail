#!/usr/bin/env bash
set -euo pipefail

REPO_SLUG="thaunknownartist/ps5-1300-holy-grail"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${WORK_DIR:-${SCRIPT_DIR}/.bundle_work}"
OUT_DIR="${OUT_DIR:-${SCRIPT_DIR}/usb_out}"

need_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
}

need_cmd curl
need_cmd jq
need_cmd unzip
need_cmd sha256sum

mkdir -p "$WORK_DIR" "$OUT_DIR"

AUTH_HEADER=()
if [[ -n "${GH_TOKEN:-}" ]]; then
  AUTH_HEADER=(-H "Authorization: Bearer ${GH_TOKEN}")
elif [[ -n "${GITHUB_TOKEN:-}" ]]; then
  AUTH_HEADER=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

RELEASE_JSON="${WORK_DIR}/release.json"
HTTP_CODE="$(curl -sSL -w "%{http_code}" \
  "${AUTH_HEADER[@]}" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/${REPO_SLUG}/releases/latest" \
  -o "$RELEASE_JSON" || true)"

if [[ "$HTTP_CODE" != "200" ]]; then
  HTTP_CODE="$(curl -sSL -w "%{http_code}" \
    "${AUTH_HEADER[@]}" \
    -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${REPO_SLUG}/releases?per_page=10" \
    -o "$RELEASE_JSON" || true)"
  if [[ "$HTTP_CODE" == "200" ]]; then
    jq -c 'if type == "array" then (.[0] // empty) else . end' "$RELEASE_JSON" > "${RELEASE_JSON}.tmp"
    mv -f "${RELEASE_JSON}.tmp" "$RELEASE_JSON"
  fi
fi

if [[ "$HTTP_CODE" != "200" || ! -s "$RELEASE_JSON" ]]; then
  echo "Could not fetch release metadata for ${REPO_SLUG} (HTTP ${HTTP_CODE})." >&2
  exit 1
fi

TAG_NAME="$(jq -r '.tag_name // "latest"' "$RELEASE_JSON")"
AIO_URL="$(jq -r '.assets[]? | select(.name == "AIO.zip") | .browser_download_url' "$RELEASE_JSON" | head -n 1 || true)"
STAGE_URL="$(jq -r '.assets[]? | select(.name == "ps5-1300-usb-stage.zip") | .browser_download_url' "$RELEASE_JSON" | head -n 1 || true)"
SUMS_URL="$(jq -r '.assets[]? | select(.name == "SHA256SUMS.txt") | .browser_download_url' "$RELEASE_JSON" | head -n 1 || true)"

ARCHIVE_URL="$AIO_URL"
ARCHIVE_NAME="AIO.zip"
if [[ -z "$ARCHIVE_URL" ]]; then
  ARCHIVE_URL="$STAGE_URL"
  ARCHIVE_NAME="ps5-1300-usb-stage.zip"
fi

if [[ -z "$ARCHIVE_URL" ]]; then
  echo "No AIO.zip or ps5-1300-usb-stage.zip found in release ${TAG_NAME}." >&2
  exit 1
fi

ARCHIVE_PATH="${WORK_DIR}/${ARCHIVE_NAME}"
echo "Downloading ${ARCHIVE_NAME} from ${TAG_NAME}..."
curl -fsSL "${AUTH_HEADER[@]}" "$ARCHIVE_URL" -o "$ARCHIVE_PATH"

if [[ -n "$SUMS_URL" ]]; then
  SUMS_PATH="${WORK_DIR}/SHA256SUMS.txt"
  curl -fsSL "${AUTH_HEADER[@]}" "$SUMS_URL" -o "$SUMS_PATH"
  EXPECTED_HASH="$(awk -v target="$ARCHIVE_NAME" '$2 == target {print $1; exit}' "$SUMS_PATH")"
  if [[ -n "$EXPECTED_HASH" ]]; then
    ACTUAL_HASH="$(sha256sum "$ARCHIVE_PATH" | awk '{print $1}')"
    if [[ "$EXPECTED_HASH" != "$ACTUAL_HASH" ]]; then
      echo "SHA-256 mismatch for ${ARCHIVE_NAME}." >&2
      exit 1
    fi
    echo "Verified SHA-256 checksum for ${ARCHIVE_NAME}."
  fi
fi

echo "Testing archive integrity..."
unzip -tq "$ARCHIVE_PATH"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
unzip -qo "$ARCHIVE_PATH" -d "$OUT_DIR"

if [[ -f "${SCRIPT_DIR}/templates/autoload.txt" ]]; then
  mkdir -p "${OUT_DIR}/ps5_autoloader"
  cp -f "${SCRIPT_DIR}/templates/autoload.txt" "${OUT_DIR}/ps5_autoloader/autoload.txt"
fi

if [[ -f "${SCRIPT_DIR}/templates/shadowmount_config.ini" ]]; then
  cp -f "${SCRIPT_DIR}/templates/shadowmount_config.ini" "${OUT_DIR}/shadowmount_config.ini"
fi

echo "Staged bundle ready at: ${OUT_DIR}"
echo "Upstream credits: aydencharles (onionHEN), EchoStretch (kstuff-ng), drakmor (shadowMountPlus, nanoDNS), darkxex (ProsperoStore), itsPLK (ps5-webkit-autoloader, ps5-y2jb-autoloader, ps5-payload-manager), jamesst20 (ps5-y2jb-installer)."
