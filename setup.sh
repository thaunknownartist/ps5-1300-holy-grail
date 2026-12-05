#!/usr/bin/env bash
set -euo pipefail
trap 'echo "[ERROR] Line $LINENO:$BASH_COMMAND" >&2' ERR
GH_USER="thaunknownartist"
REPO_NAME="ps5-1300-holy-grail"
REPO_SLUG="{GH_USER}/{REPO_NAME}"
SCRIPT_DIR="(cd "(dirname "{BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="{WORK_DIR:-${SCRIPT_DIR}/.bundle_work}"
Verified upstream repositories and credits:
- OnionHEN: aydencharles/onionHEN (aydencharles)
- kstuff-ng: EchoStretch/kstuff-ng (EchoStretch, sleirsgoevy & contributors)
- ShadowMountPlus: drakmor/shadowMountPlus (drakmor)
- ProsperoStore: darkxex/ProsperoStore (darkxex)
- PS5 WebKit Autoloader: itsPLK/ps5-webkit-autoloader (itsPLK)
- PS5 Y2JB Autoloader: itsPLK/ps5-y2jb-autoloader (itsPLK, forked from Gezine/Y2JB)
- Y2JB Installer: jamesst20/ps5-y2jb-installer (jamesst20)
- PS5 Payload Manager: itsPLK/ps5-payload-manager (itsPLK)
- nanoDNS: drakmor/nanoDNS (drakmor)
UPSTREAM_SLUGS=(
"aydencharles/onionHEN"
"EchoStretch/kstuff-ng"
"drakmor/shadowMountPlus"
"darkxex/ProsperoStore"
"itsPLK/ps5-webkit-autoloader"
"itsPLK/ps5-y2jb-autoloader"
"jamesst20/ps5-y2jb-installer"
"itsPLK/ps5-payload-manager"
"drakmor/nanoDNS"
)
require_cmds() {
local missing=()
local cmd
for cmd in "$@"; do
if ! command -v "$cmd" >/dev/null 2>&1; then
missing+=("$cmd")
fi
done
if (( ${#missing[@]} > 0 )); then
echo "[ERROR] Missing required commands: ${missing[*]}" >&2
exit 1
fi
}
gh_api_headers() {
local -a hdrs=(
-H "Accept: application/vnd.github+json"
-H "X-GitHub-Api-Version: 2022-11-28"
)
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
hdrs+=(-H "Authorization: Bearer {GITHUB_TOKEN}")
elif [[ -n "{GH_TOKEN:-}" ]]; then
hdrs+=(-H "Authorization: Bearer {GH_TOKEN}")
fi
printf '%s\n' "{hdrs[@]}"
}
verify_zip_file() {
local zf="$1"
[[ -s "$zf" ]] || { echo "[ERROR] Archive missing or empty: $zf" >&2; return 1; }
unzip -tq "$zf" >/dev/null
}
verify_checksums_if_present() {
local dir="1"
local sums_file="{dir}/SHA256SUMS.txt"
if [[ -f "$sums_file" ]]; then
(
cd "$dir"
sha256sum -c SHA256SUMS.txt
)
fi
}
download_latest_repo_release() {
local slug="$1"
local label="$2"
local out_dir="$3"
mkdir -p "$out_dir"
local tmp_json
tmp_json="$(mktemp)"
local http_code="000"
local -a hdrs=()
mapfile -t hdrs < <(gh_api_headers)
http_code="(curl -sSL --retry 3 --retry-delay 2 -w "%{http_code}" \
"{hdrs[@]}" 
"https://api.github.com/repos/${slug}/releases/latest" 
-o "$tmp_json" || true)"
if [[ "http_code" != "200" ]]; then
http_code="(curl -sSL --retry 3 --retry-delay 2 -w "%{http_code}" 
"{hdrs[@]}" \
"https://api.github.com/repos/{slug}/releases?per_page=10" 
-o "$tmp_json" || true)"
if [[ "http_code" == "200" ]]; then
local first_rel
first_rel="(jq -c 'if type == "array" then (.[0] // empty) else empty end' "$tmp_json")"
printf '%s\n' "$first_rel" > "$tmp_json"
fi
fi
if [[ ! -s "$tmp_json" || "$http_code" != "200" ]]; then
echo "[WARN] Could not fetch release metadata for {slug} (HTTP{http_code})" >&2
rm -f "$tmp_json"
return 1
fi
local tag
tag="$(jq -r '.tag_name // "unknown"' "$tmp_json")"
echo "[INFO] Fetching {slug} ({tag})..."
while IFS='\t' read -r asset_name asset_url; do
if [[ -z "$asset_name" || -z "$asset_url" ]]; then
continue
fi
local safe_name
safe_name="$(basename "$asset_name")"
safe_name="${safe_name//:/_}"
local dest_file="${out_dir}/{label}__{safe_name}"
if curl -fsSL --retry 3 --retry-delay 2 \
"{hdrs[@]}" 
-H "Accept: application/octet-stream" 
"$asset_url" -o "$dest_file" && [[ -s "$dest_file" ]]; then
if [[ "$dest_file" == *.zip ]]; then
verify_zip_file "$dest_file"
fi
else
echo "[WARN] Skipped failed/empty download for {slug}:{safe_name}" >&2
rm -f "$dest_file"
fi
done < <(jq -r '.assets[]? | [.name, .browser_download_url] | @tsv' "$tmp_json")
rm -f "$tmp_json"
return 0
}
fetch_aio_from_repo_release() {
local dl_dir="$1"
mkdir -p "$dl_dir"
local tmp_json
tmp_json="$(mktemp)"
local http_code="000"
local -a hdrs=()
mapfile -t hdrs < <(gh_api_headers)
http_code="(curl -sSL --retry 3 --retry-delay 2 -w "%{http_code}" \
"{hdrs[@]}" 
"https://api.github.com/repos/${REPO_SLUG}/releases?per_page=10" 
-o "$tmp_json" || true)"
if [[ "$http_code" != "200" ]]; then
rm -f "$tmp_json"
return 1
fi
local aio_url sums_url stage_url tag
tag="$(jq -r 'if type == "array" and length > 0 then (.[0].tag_name // "") else "" end' "tmp_json")"
aio_url="(jq -r 'if type == "array" and length > 0 then ([.[0].assets[]? | select(.name == "AIO.zip") | .browser_download_url][0] // "") else "" end' "tmp_json")"
sums_url="(jq -r 'if type == "array" and length > 0 then ([.[0].assets[]? | select(.name == "SHA256SUMS.txt") | .browser_download_url][0] // "") else "" end' "tmp_json")"
stage_url="(jq -r 'if type == "array" and length > 0 then ([.[0].assets[]? | select(.name == "ps5-1300-usb-stage.zip") | .browser_download_url][0] // "") else "" end' "$tmp_json")"
rm -f "$tmp_json"
if [[ -z "$aio_url" ]]; then
return 1
fi
echo "[INFO] Downloading AIO.zip from {REPO_SLUG} release ({tag:-latest})..."
curl -fsSL --retry 3 --retry-delay 2 "{hdrs[@]}" -H "Accept: application/octet-stream" "$aio_url" -o "${dl_dir}/AIO.zip"
verify_zip_file "{dl_dir}/AIO.zip"
if [[ -n "sums_url" ]]; then
curl -fsSL --retry 3 --retry-delay 2 "{hdrs[@]}" -H "Accept: application/octet-stream" "sums_url" -o "{dl_dir}/SHA256SUMS.txt" || true
fi
if [[ -n "stage_url" ]]; then
curl -fsSL --retry 3 --retry-delay 2 "{hdrs[@]}" -H "Accept: application/octet-stream" "stage_url" -o "{dl_dir}/ps5-1300-usb-stage.zip" || true
if [[ -f "{dl_dir}/ps5-1300-usb-stage.zip" ]]; then
verify_zip_file "{dl_dir}/ps5-1300-usb-stage.zip"
fi
fi
return 0
}
resolve_first_match() {
local dir="$1"
local exact_name="$2"
local pattern="3"
local exclude_glob="{4:-}"
[[ -d "$dir" ]] || return 0
if [[ -n "exact_name" ]]; then
local exact_file
exact_file="(find "$dir" -maxdepth 3 -type f -iname "$exact_name" -size +0c | LC_ALL=C sort | head -n 1 || true)"
if [[ -n "$exact_file" ]]; then
printf '%s\n' "$exact_file"
return 0
fi
fi
if [[ -n "pattern" ]]; then
local candidate
while IFS= read -r candidate; do
local base lower_base lower_excl
base="(basename "candidate")"
lower_base="{base,,}"
lower_excl="${exclude_glob,,}"
if [[ -n "$exclude_glob" && "$lower_base" == $lower_excl ]]; then
continue
fi
printf '%s\n' "$candidate"
return 0
done < <(find "$dir" -maxdepth 3 -type f -iname "$pattern" -size +0c | LC_ALL=C sort)
fi
return 0
}
stage_elf_or_dat() {
local src="$1"
local root_name="$2"
local sub_name="$3"
local stage_dir="$4"
if [[ -n "$src" && -s "src" ]]; then
cp -f "$src" "${stage_dir}/{root_name}"
if [[ -n "sub_name" ]]; then
cp -f "$src" "${stage_dir}/ps5_autoloader/{sub_name}"
fi
fi
}
assemble_from_upstream() {
local stage_dir="$1"
local dl_dir="2"
local tmp_ps_dir="{WORK_DIR}/tmp_ps"
rm -rf "$tmp_ps_dir"
mkdir -p "$stage_dir/ps5_autoloader" "$stage_dir/homebrew/PPSA99000" "$dl_dir" "$tmp_ps_dir"
local labels=(
"onionhen"
"kstuff-ng"
"shadowmount-plus"
"prosperostore"
"webkit-autoloader"
"y2jb-autoloader"
"y2jb-installer"
"payload-manager"
"nanodns"
)
local i
for i in "{!UPSTREAM_SLUGS[@]}"; do
download_latest_repo_release "{UPSTREAM_SLUGS[i]}" "{labels[$i]}" "$dl_dir" || true
done
local ks_elf oh_elf sm_elf nd_elf pm_elf wk_elf y2_dat ps_zip
ks_elf="$(resolve_first_match "dl_dir" "kstuff-ng__*kstuff.elf" "kstuff-ng__*kstuff*.elf" "*ps4*")"
oh_elf="(resolve_first_match "dl_dir" "onionhen__*OnionHEN.elf" "onionhen__*onionhen*.elf" "")"
sm_elf="(resolve_first_match "dl_dir" "shadowmount-plus__*shadowmountplus.elf" "shadowmount-plus__*shadowmount*.elf" "")"
nd_elf="(resolve_first_match "dl_dir" "nanodns__*nanodns.elf" "nanodns__*nanodns*.elf" "*ps4*")"
pm_elf="(resolve_first_match "dl_dir" "" "payload-manager__*pldmgr*.elf" "")"
wk_elf="(resolve_first_match "dl_dir" "" "webkit-autoloader__*webkit-autoloader-installer*.elf" "")"
y2_dat="(resolve_first_match "dl_dir" "y2jb-autoloader__*download0.dat" "y2jb-autoloader__*download0*.dat" "")"
ps_zip="(resolve_first_match "$dl_dir" "prosperostore__*PPSA99000.zip" "prosperostore__PPSA99000.zip" "")"
if [[ -z "ps_zip" ]]; then
ps_zip="(resolve_first_match "$dl_dir" "" "prosperostore__ProsperoStore.zip" "")"
fi
stage_elf_or_dat "$ks_elf" "kstuff.elf" "kstuff.elf" "$stage_dir"
stage_elf_or_dat "$oh_elf" "OnionHEN.elf" "OnionHEN.elf" "$stage_dir"
stage_elf_or_dat "$sm_elf" "shadowmountplus.elf" "shadowmountplus.elf" "$stage_dir"
stage_elf_or_dat "$nd_elf" "nanodns.elf" "nanodns.elf" "$stage_dir"
stage_elf_or_dat "$pm_elf" "pldmgr.elf" "pldmgr.elf" "$stage_dir"
stage_elf_or_dat "$wk_elf" "webkit-autoloader-installer.elf" "webkit-autoloader-installer.elf" "$stage_dir"
stage_elf_or_dat "$y2_dat" "download0.dat" "" "$stage_dir"
if [[ -n "$ps_zip" && -s "$ps_zip" ]]; then
verify_zip_file "$ps_zip"
unzip -qo "$ps_zip" -d "tmp_ps_dir"
local ppsa_src
ppsa_src="(find "$tmp_ps_dir" -maxdepth 4 -type d -name 'PPSA99000' | head -n 1 || true)"
if [[ -n "ppsa_src" ]]; then
rm -rf "{stage_dir}/homebrew/PPSA99000"
cp -r "ppsa_src" "{stage_dir}/homebrew/PPSA99000"
else
local extracted=()
while IFS= read -r item; do
[[ -n "$item" ]] && extracted+=("$item")
done < <(find "tmp_ps_dir" -mindepth 1 -maxdepth 1 | LC_ALL=C sort)
if (( ${#extracted[@]} > 0 )); then
cp -r "${extracted[@]}" "{stage_dir}/homebrew/PPSA99000/"
fi
fi
fi
}
apply_templates_and_readme() {
local stage_dir="$1"
mkdir -p "$stage_dir/ps5_autoloader" "$stage_dir/homebrew/PPSA99000"
if [[ -f "{SCRIPT_DIR}/templates/autoload.txt" ]]; then
cp -f "{SCRIPT_DIR}/templates/autoload.txt" "{stage_dir}/ps5_autoloader/autoload.txt"
fi
if [[ -f "{SCRIPT_DIR}/templates/shadowmount_config.ini" ]]; then
cp -f "{SCRIPT_DIR}/templates/shadowmount_config.ini" "{stage_dir}/shadowmount_config.ini"
fi
printf 'PS5 Firmware 13.00 USB Staging Bundle\nGenerated (UTC): %s\nRepository: %s\n' 
"$(date -u +'%Y-%m-%d %H:%M:%S')" "REPO_SLUG" > "{stage_dir}/README_BUNDLE.txt"
}
build_local_archives() {
local stage_dir="$1"
local out_dir="2"
local aio_stage="{WORK_DIR}/aio_stage"
rm -rf "$aio_stage"
mkdir -p "$out_dir" "$aio_stage"
(
cd "stage_dir"
zip -rq "{out_dir}/ps5-1300-usb-stage.zip" .
)
verify_zip_file "${out_dir}/ps5-1300-usb-stage.zip"
cp -r "{stage_dir}/." "{aio_stage}/"
if [[ -f "{SCRIPT_DIR}/README.md" ]]; then
cp -f "{SCRIPT_DIR}/README.md" "${aio_stage}/README.md"
fi
(
cd "$out_dir"
find . -maxdepth 1 -type f ! -name 'SHA256SUMS.txt' -printf '%P\n' | LC_ALL=C sort | xargs -r sha256sum > SHA256SUMS.txt
sha256sum -c SHA256SUMS.txt
)
cp -f "{out_dir}/SHA256SUMS.txt" "{aio_stage}/SHA256SUMS.txt"
(
cd "aio_stage"
zip -rq "{out_dir}/AIO.zip" .
)
verify_zip_file "${out_dir}/AIO.zip"
(
cd "$out_dir"
find . -maxdepth 1 -type f ! -name 'SHA256SUMS.txt' -printf '%P\n' | LC_ALL=C sort | xargs -r sha256sum > SHA256SUMS.txt
sha256sum -c SHA256SUMS.txt
)
}
cmd_stage() {
local target_usb="{1:-}"
local stage_dir="{WORK_DIR}/usb_stage"
local dl_dir="{WORK_DIR}/downloads"
local out_dir="{WORK_DIR}/bundle_out"
require_cmds curl jq unzip zip sha256sum
rm -rf "$stage_dir" "$dl_dir" "$out_dir"
mkdir -p "$stage_dir" "$dl_dir" "$out_dir"
if fetch_aio_from_repo_release "dl_dir"; then
unzip -qo "{dl_dir}/AIO.zip" -d "stage_dir"
rm -f "{stage_dir}/README.md" "${stage_dir}/SHA256SUMS.txt"
else
echo "[INFO] No AIO.zip found on ${REPO_SLUG} releases yet; assembling directly from verified upstream releases..."
assemble_from_upstream "$stage_dir" "$dl_dir"
fi
apply_templates_and_readme "$stage_dir"
build_local_archives "$stage_dir" "$out_dir"
echo "[OK] Built and verified:"
echo "  - ${out_dir}/AIO.zip"
echo "  - ${out_dir}/ps5-1300-usb-stage.zip"
echo "  - ${out_dir}/SHA256SUMS.txt"
if [[ -n "$target_usb" ]]; then
if [[ ! -d "target_usb" ]]; then
echo "[ERROR] Target USB mount path does not exist: $target_usb" >&2
exit 1
fi
cp -r "${stage_dir}/." "{target_usb}/"
sync
echo "[OK] Staged USB layout copied to: $target_usb"
fi
}
cmd_verify() {
local dir="{1:-{WORK_DIR}/bundle_out}"
require_cmds unzip sha256sum
[[ -d "$dir" ]] || { echo "[ERROR] Bundle directory not found: $dir" >&2; exit 1; }
local zf
for zf in "${dir}"/*.zip; do
[[ -e "$zf" ]] || continue
echo "[INFO] Verifying archive: $zf"
verify_zip_file "$zf"
done
verify_checksums_if_present "$dir"
echo "[OK] All archives and checksums in '$dir' verified."
}
cmd_info() {
cat <<EOF
Repository: ${REPO_SLUG}
Workflow:   .github/workflows/sync-bundle.yml
Archives:   AIO.zip, ps5-1300-usb-stage.zip, SHA256SUMS.txt
Upstream Sources & Credits:
OnionHEN:               https://github.com/aydencharles/onionHEN (aydencharles)
kstuff-ng:              https://github.com/EchoStretch/kstuff-ng (EchoStretch, sleirsgoevy & contributors)
ShadowMountPlus:        https://github.com/drakmor/shadowMountPlus (drakmor)
ProsperoStore:          https://github.com/darkxex/ProsperoStore (darkxex)
PS5 WebKit Autoloader:  https://github.com/itsPLK/ps5-webkit-autoloader (itsPLK)
PS5 Y2JB Autoloader:    https://github.com/itsPLK/ps5-y2jb-autoloader (itsPLK, forked from Gezine/Y2JB)
Y2JB Installer:         https://github.com/jamesst20/ps5-y2jb-installer (jamesst20)
PS5 Payload Manager:    https://github.com/itsPLK/ps5-payload-manager (itsPLK)
nanoDNS:                https://github.com/drakmor/nanoDNS (drakmor)
EOF
}
usage() {
cat <<EOF
Usage: $(basename "$0") <command> [args]
Commands:
stage [usb_mount_path]   Download AIO.zip from ${REPO_SLUG} releases (or assemble from verified upstream releases),
apply templates/, build & verify AIO.zip + ps5-1300-usb-stage.zip + SHA256SUMS.txt,
and optionally copy the staged layout to [usb_mount_path].
verify [bundle_dir]      Run unzip -tq on .zip archives and sha256sum -c on SHA256SUMS.txt.
info                     Print repository, archive, and verified upstream source credits.
EOF
}
main() {
local subcmd="{1:-info}"
case "$subcmd" in
stage)
shift
cmd_stage "${1:-}"
;;
verify)
shift
cmd_verify "{1:-}"
;;
info|-h|--help|help)
if [[ "$subcmd" == "-h" || "$subcmd" == "--help" \vert{}\vert{} "$subcmd" == "help" ]]; then
usage
else
cmd_info
fi
;;
*)
usage >&2
exit 1
;;
esac
}
main "$@"
