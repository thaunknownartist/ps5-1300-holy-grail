@echo off
setlocal DisableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "TARGET_DIR="
set "ARCHIVE_SOURCE="
set "BUNDLE_REPO="
set "AUTO_FETCH=1"
set "REQUIRE_ARCHIVE=0"
set "CHECK_ONLY=0"
set "NO_SHA=0"
set "FORCE=0"
set "DRY_RUN=0"
set "NO_PROMPT=0"
set "HAS_ARGS=0"

if not "%PS5_BUNDLE_REPO%"=="" set "BUNDLE_REPO=%PS5_BUNDLE_REPO%"
if "%BUNDLE_REPO%"=="" if not "%GITHUB_REPOSITORY%"=="" set "BUNDLE_REPO=%GITHUB_REPOSITORY%"
if "%BUNDLE_REPO%"=="" set "BUNDLE_REPO=thaunknownartist/ps5-1300-holy-grail"

:parse_args
if "%~1"=="" goto args_done
set "HAS_ARGS=1"
if /I "%~1"=="-h" goto show_help
if /I "%~1"=="--help" goto show_help
if /I "%~1"=="-t" (
  if "%~2"=="" goto err_missing_val
  set "TARGET_DIR=%~2"
  shift
  shift
  goto parse_args
)
if /I "%~1"=="--target" (
  if "%~2"=="" goto err_missing_val
  set "TARGET_DIR=%~2"
  shift
  shift
  goto parse_args
)
if /I "%~1"=="-a" (
  if "%~2"=="" goto err_missing_val
  set "ARCHIVE_SOURCE=%~2"
  shift
  shift
  goto parse_args
)
if /I "%~1"=="--archive" (
  if "%~2"=="" goto err_missing_val
  set "ARCHIVE_SOURCE=%~2"
  shift
  shift
  goto parse_args
)
if /I "%~1"=="--repo" (
  if "%~2"=="" goto err_missing_val
  set "BUNDLE_REPO=%~2"
  shift
  shift
  goto parse_args
)
if /I "%~1"=="--auto-fetch" (
  set "AUTO_FETCH=1"
  shift
  goto parse_args
)
if /I "%~1"=="--no-auto-fetch" (
  set "AUTO_FETCH=0"
  shift
  goto parse_args
)
if /I "%~1"=="--require-archive" (
  set "REQUIRE_ARCHIVE=1"
  shift
  goto parse_args
)
if /I "%~1"=="-c" (
  set "CHECK_ONLY=1"
  shift
  goto parse_args
)
if /I "%~1"=="--check-only" (
  set "CHECK_ONLY=1"
  shift
  goto parse_args
)
if /I "%~1"=="--no-sha" (
  set "NO_SHA=1"
  shift
  goto parse_args
)
if /I "%~1"=="-f" (
  set "FORCE=1"
  shift
  goto parse_args
)
if /I "%~1"=="--force" (
  set "FORCE=1"
  shift
  goto parse_args
)
if /I "%~1"=="-n" (
  set "DRY_RUN=1"
  shift
  goto parse_args
)
if /I "%~1"=="--dry-run" (
  set "DRY_RUN=1"
  shift
  goto parse_args
)
if /I "%~1"=="--no-prompt" (
  set "NO_PROMPT=1"
  shift
  goto parse_args
)
if "%TARGET_DIR%"=="" (
  set "TARGET_DIR=%~1"
  shift
  goto parse_args
)
echo [setup.bat] ERROR: Unknown or unexpected argument: %~1 >&2
exit /b 1

:err_missing_val
echo [setup.bat] ERROR: Missing value for %~1 >&2
exit /b 1

:show_help
echo Usage: setup.bat [OPTIONS] [TARGET_DIR]
echo.
echo Stages and verifies a PS5 Firmware 13.00 USB or staging directory on Windows.
echo Running with no arguments opens a single unified interactive control center
echo with one-key presets ("USB Prep + Verify" and "Local Folder Stage"), drive/zip
echo selection, option toggles, and layout verification in one place.
echo.
echo Options:
echo   -t, --target DIR        Target folder or USB drive root (e.g. .\ps5_usb_stage or E:\)
echo   -a, --archive SRC       Local .zip path or HTTP(S) URL (or PS5_BUNDLE_ARCHIVE)
echo       --repo OWNER/REPO   GitHub repo slug (default: thaunknownartist/ps5-1300-holy-grail)
echo       --auto-fetch        Enable release download when no local zip is found (default)
echo       --no-auto-fetch     Disable automatic remote release downloads
echo       --require-archive   Exit non-zero if no valid archive is found or downloaded
echo   -c, --check-only        Verify existing target layout and SHA256SUMS.txt without writing
echo       --no-sha            Skip SHA-256 verification
echo   -f, --force             Overwrite existing files in target directory
echo   -n, --dry-run           Print planned actions without modifying files
echo       --no-prompt         Skip interactive hub and run directly with current settings
echo   -h, --help              Display this help text and exit
exit /b 0

:args_done
set "PS_SCRIPT=%TEMP%\ps5_setup_runner_%RANDOM%_%RANDOM%.ps1"

(
echo param(
echo     [string]$TargetDir,
echo     [string]$ArchiveSource,
echo     [string]$BundleRepo,
echo     [int]$AutoFetch,
echo     [int]$RequireArchive,
echo     [int]$CheckOnly,
echo     [int]$NoSha,
echo     [int]$Force,
echo     [int]$DryRun,
echo     [int]$NoPrompt,
echo     [int]$HasArgs
echo ^)
echo Set-StrictMode -Version Latest
echo $ErrorActionPreference = 'Stop'
echo.
echo function Write-Info([string]$m^) { [Console]::Error.WriteLine("[setup.bat] $m"^) }
echo function Write-Warn([string]$m^) { [Console]::Error.WriteLine("[setup.bat] WARNING: $m"^) }
echo function Write-Err([string]$m^)  { [Console]::Error.WriteLine("[setup.bat] ERROR: $m"^) }
echo.
echo function Test-IsValidZip([string]$ZipPath^) {
echo     if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf^)^) { return $false }
echo     if ((Get-Item -LiteralPath $ZipPath^).Length -lt 4^) { return $false }
echo     $stream = $null
echo     try {
echo         $stream = [System.IO.File]::OpenRead($ZipPath^)
echo         return ($stream.ReadByte(^) -eq 0x50 -and $stream.ReadByte(^) -eq 0x4B -and $stream.ReadByte(^) -eq 0x03 -and $stream.ReadByte(^) -eq 0x04^)
echo     } catch { return $false }
echo     finally { if ($null -ne $stream^) { $stream.Dispose(^) } }
echo }
echo.
echo function Get-CandidateLocalZips {
echo     $cwdPath = (Get-Location^).Path
echo     $downloadsDir = if (-not [string]::IsNullOrWhiteSpace([string]$env:USERPROFILE^)^) { Join-Path -Path $env:USERPROFILE -ChildPath 'Downloads' } else { '' }
echo     $searchDirs = New-Object System.Collections.Generic.List[string]
echo     foreach ($d in @($cwdPath, (Join-Path -Path $cwdPath -ChildPath 'bundle_assets'^), $downloadsDir^)^) {
echo         if (-not [string]::IsNullOrWhiteSpace($d^) -and (-not $searchDirs.Contains($d^)^) -and (Test-Path -LiteralPath $d -PathType Container^)^) {
echo             $searchDirs.Add($d^)
echo         }
echo     }
echo     $found = New-Object System.Collections.Generic.List[string]
echo     foreach ($dir in $searchDirs^) {
echo         foreach ($zf in @(Get-ChildItem -LiteralPath $dir -File -Filter '*.zip' -ErrorAction SilentlyContinue^)^) {
echo             if ((-not $found.Contains($zf.FullName^)^) -and (Test-IsValidZip -ZipPath $zf.FullName^)^) {
echo                 $found.Add($zf.FullName^)
echo             }
echo         }
echo     }
echo     return $found.ToArray()
echo }
echo.
echo function Get-DriveCandidates {
echo     $drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue ^|
echo         Where-Object { $_.DriveType -eq 2 -and -not [string]::IsNullOrWhiteSpace($_.DeviceID^) }^)
echo     if ($drives.Count -eq 0^) {
echo         $drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue ^|
echo             Where-Object { $_.DriveType -in @(2,3^) -and $_.DeviceID -ne $env:SystemDrive -and -not [string]::IsNullOrWhiteSpace($_.DeviceID^) }^)
echo     }
echo     return @($drives^)
echo }
echo.
echo function Browse-LocalZipDialog {
echo     $picked = ''
echo     try {
echo         Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
echo         $dlg = New-Object System.Windows.Forms.OpenFileDialog
echo         $dlg.Filter = "Zip Archives (*.zip)|*.zip|All Files (*.*)|*.*"
echo         $dlg.Title = "Select PS5 13.00 Bundle Archive"
echo         if ($dlg.ShowDialog(^) -eq [System.Windows.Forms.DialogResult]::OK^) {
echo             $picked = $dlg.FileName
echo         }
echo     } catch {}
echo     if ([string]::IsNullOrWhiteSpace($picked^)^) {
echo         $picked = Read-Host "Enter path to local .zip file (or blank to cancel)"
echo     }
echo     if (-not [string]::IsNullOrWhiteSpace($picked.Trim(^)^)^) {
echo         $cleanPath = $picked.Trim(^).Trim('"')
echo         if (Test-IsValidZip -ZipPath $cleanPath^) { return $cleanPath }
echo         Write-Host "Not a valid .zip file: $cleanPath"
echo     }
echo     return $null
echo }
echo.
echo function Invoke-UnifiedControlCenter([hashtable]$State^) {
echo     $drives = @(Get-DriveCandidates^)
echo     $zips = @(Get-CandidateLocalZips^)
echo.
echo     while ($true^) {
echo         $tgtLabel = if ([string]::IsNullOrWhiteSpace($State.TargetDir^)^) { "$($State.DefaultStage) [default folder]" } else { $State.TargetDir }
echo         $arcLabel = if (-not [string]::IsNullOrWhiteSpace($State.ArchiveSource^)^) {
echo             $State.ArchiveSource
echo         } elseif ($zips.Count -gt 0^) {
echo             "Auto (first local zip: $($zips[0])" + $(if ($State.AutoFetch -eq 1^) { ", then GitHub $($State.BundleRepo)" } else { ", local only" }^) + ")"
echo         } elseif ($State.AutoFetch -eq 1^) {
echo             "Auto-download latest release from GitHub ($($State.BundleRepo))"
echo         } else {
echo             "None / local only (auto-fetch off)"
echo         }
echo         $flgParts = New-Object System.Collections.Generic.List[string]
echo         if ($State.Force -eq 1^) { $flgParts.Add("Force=ON"^) } else { $flgParts.Add("Force=OFF"^) }
echo         if ($State.DryRun -eq 1^) { $flgParts.Add("DryRun=ON"^) } else { $flgParts.Add("DryRun=OFF"^) }
echo         if ($State.NoSha -eq 1^) { $flgParts.Add("SkipSHA=ON"^) } else { $flgParts.Add("SkipSHA=OFF"^) }
echo         if ($State.AutoFetch -eq 1^) { $flgParts.Add("AutoFetch=ON"^) } else { $flgParts.Add("AutoFetch=OFF"^) }
echo.
echo         Write-Host ""
echo         Write-Host "========================================================================"
echo         Write-Host "  PS5 Firmware 13.00 Bundle Stager & Verifier — Unified Control Center"
echo         Write-Host "========================================================================"
echo         Write-Host "  Destination : $tgtLabel"
echo         Write-Host "  Bundle      : $arcLabel"
echo         Write-Host "  Toggles     : $($flgParts -join ' | ')"
echo         Write-Host "------------------------------------------------------------------------"
echo         Write-Host "  [ENTER] Run Stage & Verify now with current selections"
echo         Write-Host "  [P1] Preset: USB Prep + Verify (Removable USB + Force=ON + RequireArchive=ON)"
echo         Write-Host "  [P2] Preset: Local Folder Stage ($($State.DefaultStage) + Force=ON)"
echo         Write-Host "  [1] Use default staging folder ($($State.DefaultStage))"
echo.
echo         $menuIdx = 2
echo         $driveMenuMap = @{}
echo         foreach ($d in $drives^) {
echo             $root = "$($d.DeviceID)\"
echo             $vlabel = if ([string]::IsNullOrWhiteSpace($d.VolumeName^)^) { "Unlabeled" } else { $d.VolumeName }
echo             $freeGb = if ($null -ne $d.FreeSpace^) { [math]::Round($d.FreeSpace / 1GB, 2^) } else { 0 }
echo             $tlabel = if ($d.DriveType -eq 2^) { "Removable USB" } else { "Fixed Drive" }
echo             Write-Host "  [$menuIdx] Target drive $root  ($tlabel, Label: $vlabel, Free: ${freeGb} GB^)"
echo             $driveMenuMap[$menuIdx] = $root
echo             $menuIdx++
echo         }
echo.
echo         $customTgtIdx = $menuIdx; $menuIdx++
echo         Write-Host "  [$customTgtIdx] Enter custom destination path..."
echo.
echo         $zipMenuMap = @{}
echo         foreach ($zp in $zips^) {
echo             $szMb = [math]::Round((Get-Item -LiteralPath $zp^).Length / 1MB, 2^)
echo             Write-Host "  [$menuIdx] Use local zip: $zp (${szMb} MB^)"
echo             $zipMenuMap[$menuIdx] = $zp
echo             $menuIdx++
echo         }
echo.
echo         $browseZipIdx = $menuIdx; $menuIdx++
echo         $autoArcIdx = $menuIdx; $menuIdx++
echo         $checkOnlyIdx = $menuIdx; $menuIdx++
echo         $toggleForceIdx = $menuIdx; $menuIdx++
echo         $toggleDryIdx = $menuIdx; $menuIdx++
echo         $toggleShaIdx = $menuIdx; $menuIdx++
echo         $toggleFetchIdx = $menuIdx; $menuIdx++
echo.
echo         Write-Host "  [$browseZipIdx] Browse / enter local .zip path or URL..."
echo         Write-Host "  [$autoArcIdx] Reset bundle to Auto (local zip / GitHub release)"
echo         Write-Host "  [$checkOnlyIdx] Check existing target layout & SHA-256 only (no copy)"
echo         Write-Host "  [$toggleForceIdx] Toggle Force overwrite (currently $(if ($State.Force -eq 1^) {'ON'} else {'OFF'})^)"
echo         Write-Host "  [$toggleDryIdx] Toggle Dry-Run preview (currently $(if ($State.DryRun -eq 1^) {'ON'} else {'OFF'})^)"
echo         Write-Host "  [$toggleShaIdx] Toggle Skip SHA-256 (currently $(if ($State.NoSha -eq 1^) {'ON'} else {'OFF'})^)"
echo         Write-Host "  [$toggleFetchIdx] Toggle GitHub Auto-Fetch (currently $(if ($State.AutoFetch -eq 1^) {'ON'} else {'OFF'})^)"
echo         Write-Host "  [Q] Exit without making changes"
echo         Write-Host "========================================================================"
echo.
echo         $raw = Read-Host "Choose an action [ENTER to run]"
echo         $sel = if ($null -eq $raw^) { '' } else { $raw.Trim(^) }
echo.
echo         if ([string]::IsNullOrWhiteSpace($sel^)^) {
echo             return 'RUN'
echo         }
echo         if ($sel -match '^[Qq]$'^) {
echo             return 'QUIT'
echo         }
echo         if ($sel -match '^[Pp]1$' -or $sel -match '^USB$' -i^) {
echo             $usbDrives = @($drives ^| Where-Object { $_.DriveType -eq 2 }^)
echo             if ($usbDrives.Count -ge 1^) {
echo                 $State.TargetDir = "$($usbDrives[0].DeviceID)\"
echo                 $State.Force = 1
echo                 $State.RequireArchive = 1
echo                 return 'RUN'
echo             } else {
echo                 Write-Host "No removable USB drive detected. Choose a numbered drive or [$customTgtIdx] for custom path."
echo                 continue
echo             }
echo         }
echo         if ($sel -match '^[Pp]2$' -or $sel -match '^LOCAL$' -i^) {
echo             $State.TargetDir = $State.DefaultStage
echo             $State.Force = 1
echo             return 'RUN'
echo         }
echo         if ($sel -match '^\d+$'^) {
echo             $n = [int]$sel
echo             if ($n -eq 1^) {
echo                 $State.TargetDir = $State.DefaultStage
echo                 continue
echo             }
echo             if ($driveMenuMap.ContainsKey($n^)^) {
echo                 $State.TargetDir = $driveMenuMap[$n]
echo                 continue
echo             }
echo             if ($n -eq $customTgtIdx^) {
echo                 $c = Read-Host "Enter destination path or drive (e.g. E:\ or C:\ps5_stage)"
echo                 if (-not [string]::IsNullOrWhiteSpace([string]$c^)^) {
echo                     $ct = $c.Trim(^).Trim('"')
echo                     if ($ct -match '^[A-Za-z]:$'^) { $ct = "$ct\" }
echo                     $State.TargetDir = $ct
echo                 }
echo                 continue
echo             }
echo             if ($zipMenuMap.ContainsKey($n^)^) {
echo                 $State.ArchiveSource = $zipMenuMap[$n]
echo                 continue
echo             }
echo             if ($n -eq $browseZipIdx^) {
echo                 $picked = Browse-LocalZipDialog
echo                 if (-not [string]::IsNullOrWhiteSpace([string]$picked^)^) {
echo                     $State.ArchiveSource = $picked
echo                 }
echo                 continue
echo             }
echo             if ($n -eq $autoArcIdx^) {
echo                 $State.ArchiveSource = ''
echo                 continue
echo             }
echo             if ($n -eq $checkOnlyIdx^) {
echo                 $State.CheckOnly = 1
echo                 return 'RUN'
echo             }
echo             if ($n -eq $toggleForceIdx^) {
echo                 $State.Force = if ($State.Force -eq 1^) { 0 } else { 1 }
echo                 continue
echo             }
echo             if ($n -eq $toggleDryIdx^) {
echo                 $State.DryRun = if ($State.DryRun -eq 1^) { 0 } else { 1 }
echo                 continue
echo             }
echo             if ($n -eq $toggleShaIdx^) {
echo                 $State.NoSha = if ($State.NoSha -eq 1^) { 0 } else { 1 }
echo                 continue
echo             }
echo             if ($n -eq $toggleFetchIdx^) {
echo                 $State.AutoFetch = if ($State.AutoFetch -eq 1^) { 0 } else { 1 }
echo                 continue
echo             }
echo         }
echo         Write-Host "Unrecognized input '$sel'. Press ENTER to run, choose P1/P2 or a menu number, or type Q to quit."
echo     }
echo }
echo.
echo function Invoke-FileDownload([string]$Uri, [string]$OutFile^) {
echo     try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
echo     $headers = @{
echo         'Accept'               = 'application/vnd.github+json'
echo         'X-GitHub-Api-Version' = '2022-11-28'
echo         'User-Agent'           = 'ps5-1300-setup-bat/1.0'
echo     }
echo     try {
echo         if ($PSVersionTable.PSVersion.Major -ge 6^) {
echo             Invoke-WebRequest -Uri $Uri -OutFile $OutFile -Headers $headers -MaximumRedirection 10 -TimeoutSec 120 -ErrorAction Stop ^| Out-Null
echo         } else {
echo             Invoke-WebRequest -Uri $Uri -OutFile $OutFile -Headers $headers -MaximumRedirection 10 -TimeoutSec 120 -UseBasicParsing -ErrorAction Stop ^| Out-Null
echo         }
echo         if ((Test-Path -LiteralPath $OutFile -PathType Leaf^) -and ((Get-Item -LiteralPath $OutFile^).Length -gt 0^)^) { return $true }
echo         if (Test-Path -LiteralPath $OutFile^) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
echo         return $false
echo     } catch {
echo         Write-Warn "Download failed for $Uri : $($_.Exception.Message)"
echo         if (Test-Path -LiteralPath $OutFile^) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
echo         return $false
echo     }
echo }
echo.
echo function Get-ZipAssetUrlsFromRelease([string]$JsonPath^) {
echo     $urls = New-Object System.Collections.Generic.List[string]
echo     if (-not (Test-Path -LiteralPath $JsonPath -PathType Leaf^)^) { return @() }
echo     try {
echo         $raw = Get-Content -LiteralPath $JsonPath -Raw -ErrorAction Stop
echo         if ([string]::IsNullOrWhiteSpace($raw^)^) { return @() }
echo         $parsed = $raw ^| ConvertFrom-Json -ErrorAction Stop
echo         $releases = if ($parsed -is [System.Array]^) { $parsed } elseif ($null -ne $parsed^) { @($parsed^) } else { @() }
echo         $candidates = New-Object System.Collections.ArrayList
echo         foreach ($rel in $releases^) {
echo             if ($null -eq $rel -or $null -eq $rel.assets^) { continue }
echo             foreach ($asset in $rel.assets^) {
echo                 $dl = [string]$asset.browser_download_url
echo                 $name = [string]$asset.name
echo                 if (-not [string]::IsNullOrWhiteSpace($dl^) -and ($dl -match '\.zip(\?|$)'^)^) {
echo                     $prio = 3
echo                     if ($name -eq 'AIO.zip'^) { $prio = 0 }
echo                     elseif ($name -eq 'ps5-1300-usb-stage.zip'^) { $prio = 1 }
echo                     elseif ($name -match '(1300|aio|stage)'^) { $prio = 2 }
echo                     [void]$candidates.Add([PSCustomObject]@{ Priority = $prio; Url = $dl }^)
echo                 }
echo             }
echo         }
echo         foreach ($entry in ($candidates ^| Sort-Object -Property Priority^)^) {
echo             if (-not $urls.Contains($entry.Url^)^) { $urls.Add($entry.Url^) }
echo         }
echo     } catch {}
echo     return $urls.ToArray()
echo }
echo.
echo function Get-DownloadedReleaseArchive([string]$TmpDir, [string]$RepoSlug^) {
echo     $candidateZip = Join-Path -Path $TmpDir -ChildPath 'fetched_bundle.zip'
echo     $bundleUrl = [string]$env:PS5_BUNDLE_URL
echo     if (-not [string]::IsNullOrWhiteSpace($bundleUrl^)^) {
echo         Write-Info "Downloading from PS5_BUNDLE_URL: $bundleUrl"
echo         if ((Invoke-FileDownload -Uri $bundleUrl -OutFile $candidateZip^) -and (Test-IsValidZip -ZipPath $candidateZip^)^) {
echo             Write-Info "Verified downloaded archive: $bundleUrl"
echo             return $candidateZip
echo         }
echo     }
echo     if ([string]::IsNullOrWhiteSpace($RepoSlug^)^) { return $null }
echo     Write-Info "Querying GitHub releases for $RepoSlug..."
echo     $apiLatest = "https://api.github.com/repos/$RepoSlug/releases/latest"
echo     $apiReleases = "https://api.github.com/repos/$RepoSlug/releases?per_page=10"
echo     $latestJson = Join-Path -Path $TmpDir -ChildPath 'release_latest.json'
echo     $listJson = Join-Path -Path $TmpDir -ChildPath 'release_list.json'
echo     if (Invoke-FileDownload -Uri $apiLatest -OutFile $latestJson^) {
echo         foreach ($assetUrl in (Get-ZipAssetUrlsFromRelease -JsonPath $latestJson^)^) {
echo             Write-Info "Trying release asset: $assetUrl"
echo             if ((Invoke-FileDownload -Uri $assetUrl -OutFile $candidateZip^) -and (Test-IsValidZip -ZipPath $candidateZip^)^) {
echo                 Write-Info "Verified downloaded archive: $assetUrl"
echo                 return $candidateZip
echo             }
echo         }
echo     }
echo     if (Invoke-FileDownload -Uri $apiReleases -OutFile $listJson^) {
echo         foreach ($assetUrl in (Get-ZipAssetUrlsFromRelease -JsonPath $listJson^)^) {
echo             Write-Info "Trying release asset: $assetUrl"
echo             if ((Invoke-FileDownload -Uri $assetUrl -OutFile $candidateZip^) -and (Test-IsValidZip -ZipPath $candidateZip^)^) {
echo                 Write-Info "Verified downloaded archive: $assetUrl"
echo                 return $candidateZip
echo             }
echo         }
echo     }
echo     foreach ($directUrl in @(
echo         "https://github.com/$RepoSlug/releases/latest/download/AIO.zip",
echo         "https://github.com/$RepoSlug/releases/latest/download/ps5-1300-usb-stage.zip"
echo     ^)^) {
echo         Write-Info "Trying direct release URL: $directUrl"
echo         if ((Invoke-FileDownload -Uri $directUrl -OutFile $candidateZip^) -and (Test-IsValidZip -ZipPath $candidateZip^)^) {
echo             Write-Info "Verified downloaded archive: $directUrl"
echo             return $candidateZip
echo         }
echo     }
echo     Write-Warn "No valid zip archive could be downloaded from $RepoSlug."
echo     return $null
echo }
echo.
echo function Resolve-BundleArchive([string]$TmpDir, [string]$ArchiveArg, [string]$RepoSlug, [bool]$AllowAutoFetch^) {
echo     $source = $ArchiveArg
echo     if ([string]::IsNullOrWhiteSpace($source^) -and (-not [string]::IsNullOrWhiteSpace([string]$env:PS5_BUNDLE_ARCHIVE^)^)^) {
echo         $source = [string]$env:PS5_BUNDLE_ARCHIVE
echo     }
echo     if (-not [string]::IsNullOrWhiteSpace($source^)^) {
echo         if ($source -match '^https?://'^) {
echo             $remoteZip = Join-Path -Path $TmpDir -ChildPath 'remote_archive.zip'
echo             Write-Info "Downloading archive: $source"
echo             if (-not (Invoke-FileDownload -Uri $source -OutFile $remoteZip^)^) { throw "Download failed for URL: $source" }
echo             if (-not (Test-IsValidZip -ZipPath $remoteZip^)^) { throw "Downloaded file failed zip validation: $source" }
echo             return $remoteZip
echo         }
echo         if (-not (Test-Path -LiteralPath $source -PathType Leaf^)^) { throw "Local archive not found: $source" }
echo         if (-not (Test-IsValidZip -ZipPath $source^)^) { throw "Local archive failed zip validation: $source" }
echo         return $source
echo     }
echo     $cwdPath = (Get-Location^).Path
echo     $downloadsDir = if (-not [string]::IsNullOrWhiteSpace([string]$env:USERPROFILE^)^) { Join-Path -Path $env:USERPROFILE -ChildPath 'Downloads' } else { '' }
echo     $searchDirs = New-Object System.Collections.Generic.List[string]
echo     foreach ($d in @($cwdPath, (Join-Path -Path $cwdPath -ChildPath 'bundle_assets'^), $downloadsDir^)^) {
echo         if (-not [string]::IsNullOrWhiteSpace($d^) -and (-not $searchDirs.Contains($d^)^) -and (Test-Path -LiteralPath $d -PathType Container^)^) {
echo             $searchDirs.Add($d^)
echo         }
echo     }
echo     foreach ($dir in $searchDirs^) {
echo         foreach ($zipName in @('AIO.zip', 'ps5-1300-usb-stage.zip'^)^) {
echo             $candidate = Join-Path -Path $dir -ChildPath $zipName
echo             if (Test-IsValidZip -ZipPath $candidate^) { return $candidate }
echo         }
echo     }
echo     if ($AllowAutoFetch -eq $true^) { return (Get-DownloadedReleaseArchive -TmpDir $TmpDir -RepoSlug $RepoSlug^) }
echo     return $null
echo }
echo.
echo function Test-ChecksumsFile([string]$SumsFile, [string]$BaseDir, [int]$SkipSha^) {
echo     if (-not (Test-Path -LiteralPath $SumsFile -PathType Leaf^)^) { return }
echo     if ($SkipSha -eq 1^) { Write-Warn "Skipping SHA-256 checks (SkipSHA=ON)"; return }
echo     $checked = 0
echo     $skipped = 0
echo     Write-Info "Verifying SHA-256 checksums from $(Split-Path -Path $SumsFile -Leaf^)..."
echo     foreach ($line in (Get-Content -LiteralPath $SumsFile^)^) {
echo         $trimmed = $line.Trim(^)
echo         if ([string]::IsNullOrWhiteSpace($trimmed^) -or $trimmed.StartsWith('#'^)^) { continue }
echo         if ($trimmed -notmatch '^([0-9a-fA-F]{64})\s+[* ]?(.+)$'^) { continue }
echo         $expectedHash = $matches[1].ToLowerInvariant(^)
echo         $relPath = ($matches[2].Trim(^) -replace '/', '\'^)
echo         $matchedPath = $null
echo         $c1 = Join-Path -Path $BaseDir -ChildPath $relPath
echo         $c2 = Join-Path -Path $BaseDir -ChildPath (Split-Path -Path $relPath -Leaf^)
echo         if (Test-Path -LiteralPath $c1 -PathType Leaf^) { $matchedPath = $c1 }
echo         elseif (Test-Path -LiteralPath $c2 -PathType Leaf^) { $matchedPath = $c2 }
echo         else {
echo             $leafName = Split-Path -Path $relPath -Leaf
echo             if ($leafName -match '^[^_]+__(.+)$'^) {
echo                 $c3 = Join-Path -Path $BaseDir -ChildPath $matches[1]
echo                 if (Test-Path -LiteralPath $c3 -PathType Leaf^) { $matchedPath = $c3 }
echo             }
echo         }
echo         if ($null -eq $matchedPath^) { $skipped++; continue }
echo         $actualHash = (Get-FileHash -LiteralPath $matchedPath -Algorithm SHA256^).Hash.ToLowerInvariant(^)
echo         if ($actualHash -ne $expectedHash^) { throw "SHA-256 mismatch for $relPath (expected $expectedHash, got $actualHash^)" }
echo         $checked++
echo     }
echo     if ($checked -gt 0^) { Write-Info "Verified $checked matching SHA-256 checksum(s) ($skipped unextracted entries skipped^)." }
echo     elseif ($skipped -gt 0^) { Write-Warn "No extracted files matched $(Split-Path -Path $SumsFile -Leaf^) ($skipped entries not in archive^); continuing." }
echo }
echo.
echo function Get-PayloadRoot([string]$ExtractDir^) {
echo     if (Test-Path -LiteralPath (Join-Path -Path $ExtractDir -ChildPath 'ps5_autoloader'^) -PathType Container^) { return $ExtractDir }
echo     $nested = Get-ChildItem -LiteralPath $ExtractDir -Directory -Recurse -Depth 3 -ErrorAction SilentlyContinue ^| Where-Object { $_.Name -eq 'ps5_autoloader' } ^| Select-Object -First 1
echo     if ($null -ne $nested^) { return (Split-Path -Path $nested.FullName -Parent^) }
echo     return $ExtractDir
echo }
echo.
echo function Copy-StagedFile([string]$SrcPath, [string]$DstPath, [int]$ForceFlag, [int]$DryRunFlag^) {
echo     if (-not (Test-Path -LiteralPath $SrcPath -PathType Leaf^)^) { return }
echo     if ((Get-Item -LiteralPath $SrcPath^).Length -le 0^) { return }
echo     if ($DryRunFlag -eq 1^) { Write-Output "[DRY-RUN] Copy-Item -LiteralPath `"$SrcPath`" -Destination `"$DstPath`" -Force"; return }
echo     if ((Test-Path -LiteralPath $DstPath -PathType Leaf^) -and ($ForceFlag -eq 0^)^) { Write-Warn "Exists (toggle Force=ON to overwrite): $DstPath"; return }
echo     $dstParent = Split-Path -Path $DstPath -Parent
echo     if (-not [string]::IsNullOrWhiteSpace($dstParent^) -and (-not (Test-Path -LiteralPath $dstParent -PathType Container^)^)^) {
echo         New-Item -ItemType Directory -Path $dstParent -Force ^| Out-Null
echo     }
echo     Copy-Item -LiteralPath $SrcPath -Destination $DstPath -Force
echo }
echo.
echo function Copy-StagedDirectory([string]$SrcDir, [string]$DstDir, [int]$DryRunFlag^) {
echo     if (-not (Test-Path -LiteralPath $SrcDir -PathType Container^)^) { return }
echo     if ($DryRunFlag -eq 1^) { Write-Output "[DRY-RUN] Copy-Item -Path `"$SrcDir\*`" -Destination `"$DstDir`" -Recurse -Force"; return }
echo     if (-not (Test-Path -LiteralPath $DstDir -PathType Container^)^) { New-Item -ItemType Directory -Path $DstDir -Force ^| Out-Null }
echo     Copy-Item -Path (Join-Path -Path $SrcDir -ChildPath '*'^) -Destination $DstDir -Recurse -Force
echo }
echo.
echo function Stage-PrefixedPayloads([string]$ExtractDir, [string]$TargetRoot, [int]$ForceFlag, [int]$DryRunFlag^) {
echo     $autoloadDir = Join-Path -Path $TargetRoot -ChildPath 'ps5_autoloader'
echo     $files = Get-ChildItem -LiteralPath $ExtractDir -File -Recurse -Depth 4 -ErrorAction SilentlyContinue
echo     foreach ($f in $files^) {
echo         switch -Wildcard ($f.Name^) {
echo             'kstuff-ng__kstuff.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'kstuff.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'kstuff.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'onionhen__OnionHEN.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'OnionHEN.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'OnionHEN.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'shadowmount-plus__shadowmountplus.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'shadowmountplus.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'shadowmountplus.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'nanodns__nanodns.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'nanodns.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'nanodns.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'payload-manager__pldmgr*.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'pldmgr.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'pldmgr.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'webkit-autoloader__webkit-autoloader-installer*.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'webkit-autoloader-installer.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'webkit-autoloader-installer.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'ps5upload__ps5upload*.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'ps5upload.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'ps5upload.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'dump-forge__*ps5*.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'dumpforge.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'dumpforge.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'garlic-savemgr__garlic-savemgr.elf' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'garlic-savemgr.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $autoloadDir -ChildPath 'garlic-savemgr.elf'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo             'y2jb-autoloader__download0.dat' {
echo                 Copy-StagedFile -SrcPath $f.FullName -DstPath (Join-Path -Path $TargetRoot -ChildPath 'download0.dat'^) -ForceFlag $ForceFlag -DryRunFlag $DryRunFlag
echo             }
echo         }
echo     }
echo     foreach ($pz in (Get-ChildItem -LiteralPath $ExtractDir -File -Filter '*PPSA99000*.zip' -ErrorAction SilentlyContinue^)^) {
echo         if ($pz.Length -gt 0 -and ($DryRunFlag -eq 0^)^) {
echo             $hbDir = Join-Path -Path $TargetRoot -ChildPath 'homebrew\PPSA99000'
echo             New-Item -ItemType Directory -Path $hbDir -Force ^| Out-Null
echo             Expand-Archive -LiteralPath $pz.FullName -DestinationPath $hbDir -Force -ErrorAction SilentlyContinue
echo         }
echo     }
echo }
echo.
echo function Write-AutoloadManifest([string]$TargetRoot, [int]$ForceFlag, [int]$DryRunFlag^) {
echo     $autoloadDir = Join-Path -Path $TargetRoot -ChildPath 'ps5_autoloader'
echo     $manifestPath = Join-Path -Path $autoloadDir -ChildPath 'autoload.txt'
echo     if ($DryRunFlag -eq 1^) { Write-Output "[DRY-RUN] Write manifest `"$manifestPath`""; return }
echo     if (-not (Test-Path -LiteralPath $autoloadDir -PathType Container^)^) { New-Item -ItemType Directory -Path $autoloadDir -Force ^| Out-Null }
echo     if ((Test-Path -LiteralPath $manifestPath -PathType Leaf^) -and ((Get-Item -LiteralPath $manifestPath^).Length -gt 0^) -and ($ForceFlag -eq 0^)^) { return }
echo     $orderedElfs = @('kstuff.elf','OnionHEN.elf','shadowmountplus.elf','nanodns.elf','pldmgr.elf','webkit-autoloader-installer.elf','ps5upload.elf','dumpforge.elf','garlic-savemgr.elf'^)
echo     $lines = New-Object System.Collections.Generic.List[string]
echo     foreach ($elf in $orderedElfs^) {
echo         $rootElf = Join-Path -Path $TargetRoot -ChildPath $elf
echo         $autoElf = Join-Path -Path $autoloadDir -ChildPath $elf
echo         $hasRoot = (Test-Path -LiteralPath $rootElf -PathType Leaf^) -and ((Get-Item -LiteralPath $rootElf^).Length -gt 0^)
echo         $hasAuto = (Test-Path -LiteralPath $autoElf -PathType Leaf^) -and ((Get-Item -LiteralPath $autoElf^).Length -gt 0^)
echo         if ($hasAuto^) {
echo             $lines.Add($elf^)
echo         } elseif ($hasRoot^) {
echo             Copy-Item -LiteralPath $rootElf -Destination $autoElf -Force
echo             $lines.Add($elf^)
echo         }
echo     }
echo     Set-Content -LiteralPath $manifestPath -Value ($lines -join "`n"^) -Encoding ASCII -NoNewline
echo }
echo.
echo function Test-TargetLayout([string]$TargetRoot^) {
echo     if (-not (Test-Path -LiteralPath $TargetRoot -PathType Container^)^) { throw "Target directory does not exist: $TargetRoot" }
echo     $elfs = @('kstuff.elf','OnionHEN.elf','shadowmountplus.elf','nanodns.elf','pldmgr.elf','webkit-autoloader-installer.elf','ps5upload.elf','dumpforge.elf','garlic-savemgr.elf'^)
echo     $found = 0
echo     $missing = 0
echo     Write-Output "=== PS5 Firmware 13.00 Layout Verification: $TargetRoot ==="
echo     foreach ($elf in $elfs^) {
echo         $p1 = Join-Path -Path $TargetRoot -ChildPath $elf
echo         $p2 = Join-Path -Path $TargetRoot -ChildPath "ps5_autoloader\$elf"
echo         $ok = ((Test-Path -LiteralPath $p1 -PathType Leaf^) -and ((Get-Item -LiteralPath $p1^).Length -gt 0^)^) -or
echo               ((Test-Path -LiteralPath $p2 -PathType Leaf^) -and ((Get-Item -LiteralPath $p2^).Length -gt 0^)^)
echo         if ($ok^) { $found++; Write-Output "  [OK]   $elf" } else { $missing++; Write-Output "  [MISS] $elf" }
echo     }
echo     if ((Test-Path -LiteralPath (Join-Path -Path $TargetRoot -ChildPath 'download0.dat'^) -PathType Leaf^) -and ((Get-Item -LiteralPath (Join-Path -Path $TargetRoot -ChildPath 'download0.dat'^)^).Length -gt 0^)^) {
echo         Write-Output "  [OK]   download0.dat (Y2JB autoloader)"
echo     } else {
echo         Write-Output "  [INFO] download0.dat not present (optional depending on entry point)"
echo     }
echo     if (Test-Path -LiteralPath (Join-Path -Path $TargetRoot -ChildPath 'homebrew\PPSA99000'^) -PathType Container^) {
echo         Write-Output "  [OK]   homebrew/PPSA99000 (ProsperoStore)"
echo     } else {
echo         Write-Output "  [INFO] homebrew/PPSA99000 not present"
echo     }
echo     if ((Test-Path -LiteralPath (Join-Path -Path $TargetRoot -ChildPath 'ps5_autoloader\autoload.txt'^) -PathType Leaf^) -and ((Get-Item -LiteralPath (Join-Path -Path $TargetRoot -ChildPath 'ps5_autoloader\autoload.txt'^)^).Length -gt 0^)^) {
echo         Write-Output "  [OK]   ps5_autoloader/autoload.txt"
echo     } else {
echo         Write-Output "  [WARN] ps5_autoloader/autoload.txt missing"
echo     }
echo     Write-Output "Summary: $found/$($elfs.Count^) core/tool ELFs detected ($missing missing)."
echo }
echo.
echo $defaultStage = Join-Path -Path (Get-Location^).Path -ChildPath 'ps5_usb_stage'
echo $state = @{
echo     DefaultStage   = $defaultStage
echo     TargetDir      = $TargetDir
echo     ArchiveSource  = $ArchiveSource
echo     BundleRepo     = $BundleRepo
echo     AutoFetch      = $AutoFetch
echo     RequireArchive = $RequireArchive
echo     CheckOnly      = $CheckOnly
echo     NoSha          = $NoSha
echo     Force          = $Force
echo     DryRun         = $DryRun
echo     NoPrompt       = $NoPrompt
echo }
echo.
echo $shouldShowHub = ($HasArgs -eq 0^) -and ($NoPrompt -eq 0^) -and ($CheckOnly -eq 0^)
echo if ($shouldShowHub^) {
echo     $action = Invoke-UnifiedControlCenter -State $state
echo     if ($action -eq 'QUIT'^) {
echo         Write-Info "Exited without changes."
echo         exit 0
echo     }
echo }
echo.
echo $resolvedTarget = if ([string]::IsNullOrWhiteSpace($state.TargetDir^)^) { $state.DefaultStage } else { $state.TargetDir }
echo.
echo try {
echo     if ($state.CheckOnly -eq 1^) {
echo         Test-ChecksumsFile -SumsFile (Join-Path -Path $resolvedTarget -ChildPath 'SHA256SUMS.txt'^) -BaseDir $resolvedTarget -SkipSha $state.NoSha
echo         Test-TargetLayout -TargetRoot $resolvedTarget
echo         exit 0
echo     }
echo.
echo     $tmpName = 'ps5_setup_' + [System.Guid]::NewGuid(^).ToString('N'^).Substring(0,8^)
echo     $workTmp = Join-Path -Path ([System.IO.Path]::GetTempPath(^)^) -ChildPath $tmpName
echo     New-Item -ItemType Directory -Path $workTmp -Force ^| Out-Null
echo     try {
echo         if ($state.DryRun -eq 0^) {
echo             New-Item -ItemType Directory -Path $resolvedTarget -Force ^| Out-Null
echo             New-Item -ItemType Directory -Path (Join-Path -Path $resolvedTarget -ChildPath 'ps5_autoloader'^) -Force ^| Out-Null
echo             New-Item -ItemType Directory -Path (Join-Path -Path $resolvedTarget -ChildPath 'homebrew'^) -Force ^| Out-Null
echo         }
echo         $archivePath = Resolve-BundleArchive -TmpDir $workTmp -ArchiveArg $state.ArchiveSource -RepoSlug $state.BundleRepo -AllowAutoFetch ([bool]($state.AutoFetch -ne 0^)^)
echo         if (-not [string]::IsNullOrWhiteSpace($archivePath^)^) {
echo             Write-Info "Extracting archive: $archivePath"
echo             $extractDir = Join-Path -Path $workTmp -ChildPath 'extracted'
echo             New-Item -ItemType Directory -Path $extractDir -Force ^| Out-Null
echo             Expand-Archive -LiteralPath $archivePath -DestinationPath $extractDir -Force
echo.
echo             $sumsExtracted = Join-Path -Path $extractDir -ChildPath 'SHA256SUMS.txt'
echo             $sumsBesideArchive = Join-Path -Path (Split-Path -Path $archivePath -Parent^) -ChildPath 'SHA256SUMS.txt'
echo             if (Test-Path -LiteralPath $sumsExtracted -PathType Leaf^) {
echo                 Test-ChecksumsFile -SumsFile $sumsExtracted -BaseDir $extractDir -SkipSha $state.NoSha
echo             } elseif (Test-Path -LiteralPath $sumsBesideArchive -PathType Leaf^) {
echo                 Test-ChecksumsFile -SumsFile $sumsBesideArchive -BaseDir (Split-Path -Path $archivePath -Parent^) -SkipSha $state.NoSha
echo             }
echo.
echo             $payloadRoot = Get-PayloadRoot -ExtractDir $extractDir
echo             $stagedAutoloader = Join-Path -Path $resolvedTarget -ChildPath 'ps5_autoloader'
echo             foreach ($f in @('README_BUNDLE.txt','RELEASE_NOTES.md','SHA256SUMS.txt','shadowmount_config.ini','download0.dat','kstuff.elf','OnionHEN.elf','shadowmountplus.elf','nanodns.elf','pldmgr.elf','webkit-autoloader-installer.elf','ps5upload.elf','dumpforge.elf','garlic-savemgr.elf'^)^) {
echo                 $c1 = Join-Path -Path $payloadRoot -ChildPath $f
echo                 $c2 = Join-Path -Path $payloadRoot -ChildPath "ps5_autoloader\$f"
echo                 if (Test-Path -LiteralPath $c1 -PathType Leaf^) { Copy-StagedFile -SrcPath $c1 -DstPath (Join-Path -Path $resolvedTarget -ChildPath $f^) -ForceFlag $state.Force -DryRunFlag $state.DryRun }
echo                 elseif (Test-Path -LiteralPath $c2 -PathType Leaf^) { Copy-StagedFile -SrcPath $c2 -DstPath (Join-Path -Path $resolvedTarget -ChildPath $f^) -ForceFlag $state.Force -DryRunFlag $state.DryRun }
echo             }
echo             foreach ($f in @('autoload.txt','kstuff.elf','OnionHEN.elf','shadowmountplus.elf','nanodns.elf','pldmgr.elf','webkit-autoloader-installer.elf','ps5upload.elf','dumpforge.elf','garlic-savemgr.elf'^)^) {
echo                 $c1 = Join-Path -Path $payloadRoot -ChildPath "ps5_autoloader\$f"
echo                 $c2 = Join-Path -Path $payloadRoot -ChildPath $f
echo                 if (Test-Path -LiteralPath $c1 -PathType Leaf^) { Copy-StagedFile -SrcPath $c1 -DstPath (Join-Path -Path $stagedAutoloader -ChildPath $f^) -ForceFlag $state.Force -DryRunFlag $state.DryRun }
echo                 elseif (($f -ne 'autoload.txt'^) -and (Test-Path -LiteralPath $c2 -PathType Leaf^)^) { Copy-StagedFile -SrcPath $c2 -DstPath (Join-Path -Path $stagedAutoloader -ChildPath $f^) -ForceFlag $state.Force -DryRunFlag $state.DryRun }
echo             }
echo             Stage-PrefixedPayloads -ExtractDir $extractDir -TargetRoot $resolvedTarget -ForceFlag $state.Force -DryRunFlag $state.DryRun
echo             $hbSrc = Join-Path -Path $payloadRoot -ChildPath 'homebrew'
echo             if (Test-Path -LiteralPath $hbSrc -PathType Container^) { Copy-StagedDirectory -SrcDir $hbSrc -DstDir (Join-Path -Path $resolvedTarget -ChildPath 'homebrew'^) -DryRunFlag $state.DryRun }
echo         } else {
echo             if ($state.RequireArchive -eq 1^) { throw "No valid archive found or downloaded (--require-archive)." }
echo             Write-Warn "No archive found or downloaded; verifying existing target layout without staging new payloads."
echo         }
echo         Write-AutoloadManifest -TargetRoot $resolvedTarget -ForceFlag $state.Force -DryRunFlag $state.DryRun
echo         Test-TargetLayout -TargetRoot $resolvedTarget
echo         Write-Info "Done."
echo     } finally {
echo         if (Test-Path -LiteralPath $workTmp -PathType Container^) { Remove-Item -LiteralPath $workTmp -Recurse -Force -ErrorAction SilentlyContinue }
echo     }
echo } catch {
echo     Write-Err $_.Exception.Message
echo     exit 1
echo }
) > "%PS_SCRIPT%"

set "PS_EXE=powershell.exe"
where pwsh.exe >nul 2>nul && set "PS_EXE=pwsh.exe"

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" ^
  -TargetDir "%TARGET_DIR%" ^
  -ArchiveSource "%ARCHIVE_SOURCE%" ^
  -BundleRepo "%BUNDLE_REPO%" ^
  -AutoFetch %AUTO_FETCH% ^
  -RequireArchive %REQUIRE_ARCHIVE% ^
  -CheckOnly %CHECK_ONLY% ^
  -NoSha %NO_SHA% ^
  -Force %FORCE% ^
  -DryRun %DRY_RUN% ^
  -NoPrompt %NO_PROMPT% ^
  -HasArgs %HAS_ARGS%

set "RC=%ERRORLEVEL%"
del /f /q "%PS_SCRIPT%" >nul 2>nul
if "%HAS_ARGS%"=="0" if not "%RC%"=="0" pause
exit /b %RC%