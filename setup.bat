@echo off
setlocal EnableDelayedExpansion

REM ============================================================================
REM  PS5 Firmware 13.00 AIO Bundle - Cross-Platform Staging Utility (Windows)
REM  Repository: thaunknownartist/ps5-1300-holy-grail
REM ============================================================================

set "DEFAULT_REPO=thaunknownartist/ps5-1300-holy-grail"
if not defined PS5_BUNDLE_REPO (
    set "REPO=%DEFAULT_REPO%"
) else (
    set "REPO=%PS5_BUNDLE_REPO%"
)

set "TARGET_DIR=.\ps5_usb_stage"
set "ARCHIVE_PATH="
set "AUTO_FETCH=1"
set "NO_AUTO_FETCH=0"
set "DRY_RUN=0"
set "FORCE=0"
set "SKIP_SHA=0"
set "VERIFY_ONLY=0"
set "NO_PROMPT=0"
set "LIST_ONLY=0"
set "USB_SCAN=0"
set "PRESET="
set "INTERACTIVE_MENU=1"

:parse_args
if "%~1"=="" goto :args_done
if /I "%~1"=="-a"              (set "ARCHIVE_PATH=%~2" & set "INTERACTIVE_MENU=0" & shift & shift & goto :parse_args)
if /I "%~1"=="--archive"       (set "ARCHIVE_PATH=%~2" & set "INTERACTIVE_MENU=0" & shift & shift & goto :parse_args)
if /I "%~1"=="-t"              (set "TARGET_DIR=%~2" & shift & shift & goto :parse_args)
if /I "%~1"=="--target"        (set "TARGET_DIR=%~2" & shift & shift & goto :parse_args)
if /I "%~1"=="-u"              (set "USB_SCAN=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--usb-scan"      (set "USB_SCAN=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--auto-fetch"    (set "AUTO_FETCH=1" & set "NO_AUTO_FETCH=0" & shift & goto :parse_args)
if /I "%~1"=="--no-auto-fetch" (set "AUTO_FETCH=0" & set "NO_AUTO_FETCH=1" & shift & goto :parse_args)
if /I "%~1"=="--repo"          (set "REPO=%~2" & shift & shift & goto :parse_args)
if /I "%~1"=="-c"              (set "VERIFY_ONLY=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--verify-only"   (set "VERIFY_ONLY=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="-l"              (set "LIST_ONLY=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--list-only"     (set "LIST_ONLY=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="-n"              (set "DRY_RUN=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--dry-run"       (set "DRY_RUN=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="-f"              (set "FORCE=1" & shift & goto :parse_args)
if /I "%~1"=="--force"         (set "FORCE=1" & shift & goto :parse_args)
if /I "%~1"=="--skip-sha"      (set "SKIP_SHA=1" & shift & goto :parse_args)
if /I "%~1"=="--no-prompt"     (set "NO_PROMPT=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--p1"            (set "PRESET=P1" & set "USB_SCAN=1" & set "VERIFY_ONLY=1" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="--p2"            (set "PRESET=P2" & set "TARGET_DIR=.\ps5_usb_stage" & set "INTERACTIVE_MENU=0" & shift & goto :parse_args)
if /I "%~1"=="-h"              goto :show_help
if /I "%~1"=="--help"          goto :show_help

echo [ERR]  Unknown option: %~1
goto :show_help

:show_help
call :print_banner
echo Usage: %~nx0 [options]
echo.
echo Options:
echo   -a, --archive ^<path^>     Path to local AIO.zip or ps5-1300-usb-stage.zip
echo   -t, --target ^<path^>      Target staging directory or USB drive ^(default: .\ps5_usb_stage^)
echo   -u, --usb-scan           Scan connected removable USB drives and select target
echo       --auto-fetch         Enable automatic GitHub release download ^(enabled by default^)
echo       --no-auto-fetch      Disable automatic GitHub release download ^(local archive only^)
echo       --repo ^<owner/repo^>  Override target GitHub repository ^(default: %DEFAULT_REPO%^)
echo   -c, --verify-only        Verify checksums and normalize autoload.txt in target
echo   -l, --list-only          List contents of resolved archive without extracting
echo   -n, --dry-run            Preview planned staging operations without writing files
echo   -f, --force              Overwrite existing files in target directory
echo       --skip-sha           Skip SHA-256 checksum verification
echo       --no-prompt          Run non-interactively ^(suppresses prompts^)
echo       --p1                 Preset P1: Scan/select removable USB drive and verify
echo       --p2                 Preset P2: Stage release bundle to .\ps5_usb_stage
echo   -h, --help               Show this help message
exit /b 0

:args_done

if "%NO_PROMPT%"=="0" call :print_banner

if "%USB_SCAN%"=="1" (
    call :scan_usb_drives
)

if "%INTERACTIVE_MENU%"=="1" if "%NO_PROMPT%"=="0" (
    call :interactive_menu
    if errorlevel 2 (
        echo [INFO] Exited without making changes.
        exit /b 0
    )
)

call :print_summary

if "%VERIFY_ONLY%"=="1" (
    if not exist "%TARGET_DIR%\" (
        echo [ERR]  Target directory does not exist: %TARGET_DIR%
        exit /b 1
    )
    call :normalize_autoload "%TARGET_DIR%\ps5_autoloader\autoload.txt"
    if exist "%TARGET_DIR%\SHA256SUMS.txt" (
        call :verify_checksums "%TARGET_DIR%\SHA256SUMS.txt" "%TARGET_DIR%"
        if errorlevel 1 exit /b 1
    )
    echo [OK]   Verification complete for: %TARGET_DIR%
    exit /b 0
)

set "TMP_WORK=%TEMP%\ps5_1300_stage_%RANDOM%_%RANDOM%"
mkdir "%TMP_WORK%" >nul 2>&1

if not defined ARCHIVE_PATH (
    if exist ".\AIO.zip" (
        set "ARCHIVE_PATH=.\AIO.zip"
    ) else if exist ".\ps5-1300-usb-stage.zip" (
        set "ARCHIVE_PATH=.\ps5-1300-usb-stage.zip"
    )
)

if not defined ARCHIVE_PATH (
    if "%AUTO_FETCH%"=="1" if "%NO_AUTO_FETCH%"=="0" (
        call :auto_fetch_release "%TMP_WORK%"
        if errorlevel 1 (
            call :cleanup_temp "%TMP_WORK%"
            exit /b 1
        )
    )
)

if not defined ARCHIVE_PATH (
    echo [ERR]  No archive found. Place AIO.zip or ps5-1300-usb-stage.zip here, pass -a ^<archive^>, or enable auto-fetch.
    call :cleanup_temp "%TMP_WORK%"
    exit /b 1
)

if not exist "%ARCHIVE_PATH%" (
    echo [ERR]  Archive not found: %ARCHIVE_PATH%
    call :cleanup_temp "%TMP_WORK%"
    exit /b 1
)

if "%LIST_ONLY%"=="1" (
    echo [INFO] Contents of archive: %ARCHIVE_PATH%
    powershell -NoProfile -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath '%ARCHIVE_PATH%').Path).Entries | ForEach-Object { '{0,12}  {1}' -f $_.Length, $_.FullName }"
    call :cleanup_temp "%TMP_WORK%"
    exit /b 0
)

set "EXTRACT_DIR=%TMP_WORK%\extracted"
mkdir "%EXTRACT_DIR%" >nul 2>&1
echo [INFO] Extracting archive: %ARCHIVE_PATH%
powershell -NoProfile -Command "Expand-Archive -LiteralPath (Resolve-Path -LiteralPath '%ARCHIVE_PATH%').Path -DestinationPath '%EXTRACT_DIR%' -Force"
if errorlevel 1 (
    echo [ERR]  Failed to extract archive: %ARCHIVE_PATH%
    call :cleanup_temp "%TMP_WORK%"
    exit /b 1
)

if exist "%EXTRACT_DIR%\SHA256SUMS.txt" (
    call :verify_checksums "%EXTRACT_DIR%\SHA256SUMS.txt" "%EXTRACT_DIR%"
    if errorlevel 1 (
        call :cleanup_temp "%TMP_WORK%"
        exit /b 1
    )
) else (
    for %%F in ("%ARCHIVE_PATH%") do (
        if exist "%%~dpFSHA256SUMS.txt" (
            call :verify_checksums "%%~dpFSHA256SUMS.txt" "%%~dpF"
            if errorlevel 1 (
                call :cleanup_temp "%TMP_WORK%"
                exit /b 1
            )
        )
    )
)

if "%DRY_RUN%"=="1" (
    call :render_dry_run_preview "%EXTRACT_DIR%" "%TARGET_DIR%"
    call :cleanup_temp "%TMP_WORK%"
    exit /b 0
)

if not exist "%TARGET_DIR%\" (
    mkdir "%TARGET_DIR%" >nul 2>&1
)

if "%FORCE%"=="1" (
    xcopy /E /I /Y /Q "%EXTRACT_DIR%\*" "%TARGET_DIR%\" >nul
) else (
    xcopy /E /I /Y /Q /D "%EXTRACT_DIR%\*" "%TARGET_DIR%\" >nul
)

call :normalize_autoload "%TARGET_DIR%\ps5_autoloader\autoload.txt"

set "STAGED_COUNT=0"
for /f %%C in ('powershell -NoProfile -Command "(Get-ChildItem -LiteralPath '%TARGET_DIR%' -File -Recurse -ErrorAction SilentlyContinue | Measure-Object).Count"') do set "STAGED_COUNT=%%C"

echo [OK]   Staging complete: %TARGET_DIR% ^(!STAGED_COUNT! file^(s^) present^)
call :cleanup_temp "%TMP_WORK%"
exit /b 0

REM ============================================================================
REM  Subroutines
REM ============================================================================

:print_banner
echo ======================================================================
echo   PS5 Firmware 13.00 AIO Bundle - USB ^& Staging Utility ^(Windows^)
echo ======================================================================
exit /b 0

:print_summary
set "MODE_LABEL=Stage"
if "%VERIFY_ONLY%"=="1" set "MODE_LABEL=Verify Only"
if "%LIST_ONLY%"=="1"   set "MODE_LABEL=List Archive"
if "%USB_SCAN%"=="1"    set "MODE_LABEL=!MODE_LABEL! + USB Scan"
if "%DRY_RUN%"=="1"     set "MODE_LABEL=!MODE_LABEL! ^(Dry-Run^)"

set "AF_LABEL=On ^(default^)"
if "%NO_AUTO_FETCH%"=="1" set "AF_LABEL=Off"
if "%AUTO_FETCH%"=="0"    set "AF_LABEL=Off"

set "FORCE_LABEL=No ^(skip existing^)"
if "%FORCE%"=="1" set "FORCE_LABEL=Yes ^(overwrite^)"

set "SHA_LABEL=Enabled"
if "%SKIP_SHA%"=="1" set "SHA_LABEL=Skipped"

if defined ARCHIVE_PATH (
    set "ARC_LABEL=%ARCHIVE_PATH%"
) else (
    set "ARC_LABEL=^<local check / auto-fetch^>"
)

echo ----------------------------------------------------------------------
echo   Repository:   %REPO%
echo   Mode:         !MODE_LABEL!
echo   Archive:      !ARC_LABEL!
echo   Target:       %TARGET_DIR%
echo   Auto-Fetch:   !AF_LABEL!   ^|   Force: !FORCE_LABEL!   ^|   SHA-256: !SHA_LABEL!
echo ----------------------------------------------------------------------
exit /b 0

:scan_usb_drives
echo [INFO] Scanning Windows for connected removable USB drives...
set "USB_LIST_FILE=%TEMP%\ps5_usb_drives_%RANDOM%.txt"
powershell -NoProfile -Command "$drives = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 }; $i = 0; foreach ($d in $drives) { $i++; $free = if ($d.FreeSpace) { [math]::Round($d.FreeSpace / 1GB, 2).ToString() + ' GiB free' } else { 'n/a' }; $fs = if ($d.FileSystem) { $d.FileSystem } else { 'unknown' }; $lbl = if ($d.VolumeName) { $d.VolumeName } else { 'Removable' }; Write-Output ($i.ToString() + '|' + $d.DeviceID + '\' + '|' + $lbl + '|' + $fs + '|' + $free) }" > "%USB_LIST_FILE%" 2>nul

set /a USB_COUNT=0
for /f "usebackq tokens=1-5 delims=|" %%A in ("%USB_LIST_FILE%") do (
    set /a USB_COUNT+=1
    echo   [%%A] %%B  ^(%%C, %%D, %%E^)
)

if "%USB_COUNT%"=="0" (
    echo [WARN] No removable USB drives detected.
    if exist "%USB_LIST_FILE%" del /q "%USB_LIST_FILE%" >nul 2>&1
    exit /b 1
)

if "%NO_PROMPT%"=="0" (
    set "USB_PICK="
    set /p "USB_PICK=Select USB drive [1-%USB_COUNT%] or press Enter to keep [%TARGET_DIR%]: "
    if defined USB_PICK (
        for /f "usebackq tokens=1-5 delims=|" %%A in ("%USB_LIST_FILE%") do (
            if "%%A"=="!USB_PICK!" (
                set "TARGET_DIR=%%B"
                echo [OK]   Selected USB target: !TARGET_DIR!
            )
        )
    )
) else (
    for /f "usebackq tokens=1-5 delims=|" %%A in ("%USB_LIST_FILE%") do (
        if "%%A"=="1" (
            set "TARGET_DIR=%%B"
            echo [OK]   Auto-selected first detected USB drive: !TARGET_DIR!
        )
    )
)

if exist "%USB_LIST_FILE%" del /q "%USB_LIST_FILE%" >nul 2>&1
exit /b 0

:interactive_menu
:menu_loop
call :print_summary
echo   [1] Stage release bundle to target ^(%TARGET_DIR%^)
echo   [2] Scan ^& select removable USB drive ^(--usb-scan^)
echo   [3] Toggle Auto-Fetch from GitHub ^(!AF_LABEL!^)
echo   [4] Toggle Force Overwrite ^(!FORCE_LABEL!^)
echo   [5] Toggle Dry-Run Preview ^(%DRY_RUN%^)
echo   [6] Verify existing target directory ^(%TARGET_DIR%^)
echo   [7] Change target directory manually
echo   [8] Apply Preset P1 ^(USB Scan + Verify^) / P2 ^(Stage .\ps5_usb_stage^)
echo   [q] Quit
echo.
set "MENU_CHOICE=1"
set /p "MENU_CHOICE=Select an option [1-8, q] (Enter = 1): "
if "%MENU_CHOICE%"=="" set "MENU_CHOICE=1"

if "%MENU_CHOICE%"=="1" exit /b 0
if "%MENU_CHOICE%"=="2" (
    set "USB_SCAN=1"
    call :scan_usb_drives
    goto :menu_loop
)
if "%MENU_CHOICE%"=="3" (
    if "%AUTO_FETCH%"=="1" if "%NO_AUTO_FETCH%"=="0" (
        set "AUTO_FETCH=0"
        set "NO_AUTO_FETCH=1"
    ) else (
        set "AUTO_FETCH=1"
        set "NO_AUTO_FETCH=0"
    )
    goto :menu_loop
)
if "%MENU_CHOICE%"=="4" (
    if "%FORCE%"=="1" (set "FORCE=0") else (set "FORCE=1")
    goto :menu_loop
)
if "%MENU_CHOICE%"=="5" (
    if "%DRY_RUN%"=="1" (set "DRY_RUN=0") else (set "DRY_RUN=1")
    goto :menu_loop
)
if "%MENU_CHOICE%"=="6" (
    set "VERIFY_ONLY=1"
    exit /b 0
)
if "%MENU_CHOICE%"=="7" (
    set "NEW_TARGET="
    set /p "NEW_TARGET=Enter target path [%TARGET_DIR%]: "
    if defined NEW_TARGET set "TARGET_DIR=!NEW_TARGET!"
    goto :menu_loop
)
if "%MENU_CHOICE%"=="8" (
    set "P_CHOICE="
    set /p "P_CHOICE=Enter preset [P1 or P2]: "
    if /I "!P_CHOICE!"=="P1" (
        set "PRESET=P1"
        set "USB_SCAN=1"
        set "VERIFY_ONLY=1"
        call :scan_usb_drives
        exit /b 0
    )
    if /I "!P_CHOICE!"=="P2" (
        set "PRESET=P2"
        set "TARGET_DIR=.\ps5_usb_stage"
        exit /b 0
    )
    echo [WARN] Unknown preset: !P_CHOICE!
    goto :menu_loop
)
if /I "%MENU_CHOICE%"=="q" exit /b 2
echo [WARN] Invalid selection: %MENU_CHOICE%
goto :menu_loop

:auto_fetch_release
set "FETCH_DIR=%~1"
echo [INFO] Querying latest release from GitHub repository: %REPO%
set "FETCH_META=%FETCH_DIR%\release_asset.txt"

powershell -NoProfile -Command "$ProgressPreference = 'SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $headers = @{ 'User-Agent' = 'ps5-1300-aio-setup'; 'Accept' = 'application/vnd.github+json' }; $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/%REPO%/releases/latest' -Headers $headers; $candidates = @('AIO.zip', 'ps5-1300-usb-stage.zip'); $chosen = $null; foreach ($c in $candidates) { $found = $rel.assets | Where-Object { $_.name -eq $c } | Select-Object -First 1; if ($found) { $chosen = $found; break } }; if (-not $chosen) { throw 'No AIO.zip or ps5-1300-usb-stage.zip asset found in release.' }; $sums = $rel.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1; $sumsUrl = if ($sums) { $sums.browser_download_url } else { '' }; Set-Content -LiteralPath '%FETCH_META%' -Encoding UTF8 -Value (@($rel.tag_name, $chosen.name, $chosen.browser_download_url, $chosen.size, $sumsUrl))"

if errorlevel 1 (
    echo [ERR]  Failed to query GitHub release metadata for %REPO%
    exit /b 1
)

set "REL_TAG="
set "ASSET_NAME="
set "ASSET_URL="
set "ASSET_SIZE="
set "SUMS_URL="
set /a LINE_IDX=0

for /f "usebackq delims=" %%L in ("%FETCH_META%") do (
    set /a LINE_IDX+=1
    if !LINE_IDX!==1 set "REL_TAG=%%L"
    if !LINE_IDX!==2 set "ASSET_NAME=%%L"
    if !LINE_IDX!==3 set "ASSET_URL=%%L"
    if !LINE_IDX!==4 set "ASSET_SIZE=%%L"
    if !LINE_IDX!==5 set "SUMS_URL=%%L"
)

if not defined ASSET_URL (
    echo [ERR]  Could not resolve release asset download URL from %REPO%
    exit /b 1
)

if defined REL_TAG echo [INFO] Resolved latest release tag: %REL_TAG%
set "OUT_ARCHIVE=%FETCH_DIR%\%ASSET_NAME%"
echo [INFO] Downloading %ASSET_NAME% from %REPO%...

powershell -NoProfile -Command "$ProgressPreference = 'SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%ASSET_URL%' -OutFile '%OUT_ARCHIVE%' -Headers @{ 'User-Agent' = 'ps5-1300-aio-setup' }"
if errorlevel 1 (
    echo [ERR]  Failed to download %ASSET_NAME%
    exit /b 1
)

if defined SUMS_URL (
    set "OUT_SUMS=%FETCH_DIR%\SHA256SUMS.txt"
    echo [INFO] Downloading SHA256SUMS.txt...
    powershell -NoProfile -Command "$ProgressPreference = 'SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%SUMS_URL%' -OutFile '%OUT_SUMS%' -Headers @{ 'User-Agent' = 'ps5-1300-aio-setup' }" >nul 2>&1
    if exist "%OUT_SUMS%" (
        call :verify_checksums "%OUT_SUMS%" "%FETCH_DIR%"
        if errorlevel 1 exit /b 1
    )
)

set "ARCHIVE_PATH=%OUT_ARCHIVE%"
echo [OK]   Auto-fetched archive ready: %ARCHIVE_PATH%
exit /b 0

:verify_checksums
set "SUMS_FILE=%~1"
set "WORK_DIR=%~2"
if "%SKIP_SHA%"=="1" (
    echo [WARN] Skipping SHA-256 verification ^(--skip-sha set^)
    exit /b 0
)
if not exist "%SUMS_FILE%" (
    echo [WARN] SHA256SUMS.txt not found at %SUMS_FILE%; skipping checksum check
    exit /b 0
)

echo [INFO] Verifying SHA-256 checksums for present files using %SUMS_FILE%
powershell -NoProfile -Command "$sumsPath = (Resolve-Path -LiteralPath '%SUMS_FILE%').Path; $baseDir = (Resolve-Path -LiteralPath '%WORK_DIR%').Path; $lines = Get-Content -LiteralPath $sumsPath; $checked = 0; $skipped = 0; $failed = 0; foreach ($line in $lines) { if ([string]::IsNullOrWhiteSpace($line)) { continue }; if ($line -match '^([0-9a-fA-F]{64})\s+[\* ]?(.+)$') { $expected = $matches[1].ToLower(); $rel = ($matches[2].Trim() -replace '/', '\'); $candidate = Join-Path $baseDir $rel; if (Test-Path -LiteralPath $candidate -PathType Leaf) { $checked++; $actual = (Get-FileHash -LiteralPath $candidate -Algorithm SHA256).Hash.ToLower(); if ($actual -eq $expected) { Write-Host ('  [OK]  ' + $rel) } else { Write-Host ('  [FAIL] ' + $rel + ' (expected ' + $expected + ', got ' + $actual + ')'); $failed++ } } else { $skipped++ } } }; Write-Host ('[INFO] Checksum summary: ' + $checked + ' checked, ' + $skipped + ' release-only skipped, ' + $failed + ' failed'); if ($failed -gt 0) { exit 1 }"
if errorlevel 1 (
    echo [ERR]  SHA-256 checksum verification failed
    exit /b 1
)
echo [OK]   SHA-256 checksum verification passed
exit /b 0

:normalize_autoload
set "AUTOLOAD_FILE=%~1"
if not exist "%AUTOLOAD_FILE%" exit /b 0
if "%DRY_RUN%"=="1" (
    echo [DRY]  Would normalize LF line endings on %AUTOLOAD_FILE%
    exit /b 0
)
powershell -NoProfile -Command "$p = (Resolve-Path -LiteralPath '%AUTOLOAD_FILE%').Path; $txt = [System.IO.File]::ReadAllText($p) -replace \"`r`n\", \"`n\" -replace \"`r\", \"`n\"; $utf8NoBom = New-Object System.Text.UTF8Encoding($false); [System.IO.File]::WriteAllText($p, $txt, $utf8NoBom)"
echo [OK]   Normalized LF line endings: %AUTOLOAD_FILE%
exit /b 0

:render_dry_run_preview
set "SRC_ROOT=%~1"
set "DST_ROOT=%~2"
echo [DRY]  Dry-run preview mode active - no files written to: %DST_ROOT%
echo.
echo Planned Staging Operations ^(force=%FORCE%^):
powershell -NoProfile -Command "$src = (Resolve-Path -LiteralPath '%SRC_ROOT%').Path; $dst = '%DST_ROOT%'; $force = [int]'%FORCE%'; $files = Get-ChildItem -LiteralPath $src -File -Recurse | Sort-Object FullName; $total = 0; $copy = 0; $skip = 0; $bytes = 0; $shown = 0; $limit = 200; foreach ($f in $files) { $total++; $rel = $f.FullName.Substring($src.Length).TrimStart('\','/'); $targetFile = Join-Path $dst $rel; if ((Test-Path -LiteralPath $targetFile) -and ($force -eq 0)) { $skip++; if ($shown -lt $limit) { Write-Host ('  [SKIP]      ' + $rel + ' (exists; pass -f to overwrite)'); $shown++ } } elseif ((Test-Path -LiteralPath $targetFile) -and ($force -eq 1)) { $copy++; $bytes += $f.Length; if ($shown -lt $limit) { Write-Host ('  [OVERWRITE] ' + $rel + ' (' + $f.Length + ' bytes)'); $shown++ } } else { $copy++; $bytes += $f.Length; if ($shown -lt $limit) { Write-Host ('  [CREATE]    ' + $rel + ' (' + $f.Length + ' bytes)'); $shown++ } } }; if ($total -gt $shown) { Write-Host ('  ... and ' + ($total - $shown) + ' more file(s) not listed individually') }; Write-Host ''; Write-Host ('Dry-Run Summary: ' + $total + ' file(s) scanned | ' + $copy + ' to copy/overwrite (' + $bytes + ' bytes) | ' + $skip + ' skipped')"
if exist "%SRC_ROOT%\ps5_autoloader\autoload.txt" (
    echo [DRY]  Would normalize LF line endings on %DST_ROOT%\ps5_autoloader\autoload.txt
)
exit /b 0

:cleanup_temp
set "CLEAN_DIR=%~1"
if defined CLEAN_DIR if exist "%CLEAN_DIR%\" (
    rmdir /s /q "%CLEAN_DIR%" >nul 2>&1
)
exit /b 0
