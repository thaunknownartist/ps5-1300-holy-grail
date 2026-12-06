@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: PS5 Firmware 13.00 Release Bundle - Unified Windows Staging & Control Center
:: ============================================================================

set "DEFAULT_TARGET=.\ps5_usb_stage"
set "TARGET_DIR=%DEFAULT_TARGET%"
set "ARCHIVE_PATH="
set "MODE=STAGE"
set "NO_PROMPT=0"
set "FORCE_OVERWRITE=0"
set "DRY_RUN=0"
set "SKIP_SHA=0"
set "AUTO_FETCH=0"

:parse_args
if "%~1"=="" goto args_done
if /I "%~1"=="-c" (set "MODE=CHECK" & shift & goto parse_args)
if /I "%~1"=="--check" (set "MODE=CHECK" & shift & goto parse_args)
if /I "%~1"=="-n" (set "DRY_RUN=1" & shift & goto parse_args)
if /I "%~1"=="--dry-run" (set "DRY_RUN=1" & shift & goto parse_args)
if /I "%~1"=="-f" (set "FORCE_OVERWRITE=1" & shift & goto parse_args)
if /I "%~1"=="--force" (set "FORCE_OVERWRITE=1" & shift & goto parse_args)
if /I "%~1"=="--skip-sha" (set "SKIP_SHA=1" & shift & goto parse_args)
if /I "%~1"=="--auto-fetch" (set "AUTO_FETCH=1" & shift & goto parse_args)
if /I "%~1"=="--no-prompt" (set "NO_PROMPT=1" & shift & goto parse_args)
if /I "%~1"=="-t" (if "%~2"=="" (echo [ERROR] Missing value for -t & exit /b 1) & set "TARGET_DIR=%~2" & shift & shift & goto parse_args)
if /I "%~1"=="--target" (if "%~2"=="" (echo [ERROR] Missing value for --target & exit /b 1) & set "TARGET_DIR=%~2" & shift & shift & goto parse_args)
if /I "%~1"=="-a" (if "%~2"=="" (echo [ERROR] Missing value for -a & exit /b 1) & set "ARCHIVE_PATH=%~2" & shift & shift & goto parse_args)
if /I "%~1"=="--archive" (if "%~2"=="" (echo [ERROR] Missing value for --archive & exit /b 1) & set "ARCHIVE_PATH=%~2" & shift & shift & goto parse_args)
if /I "%~1"=="-h" goto show_help
if /I "%~1"=="--help" goto show_help

echo [WARN] Ignoring unrecognized argument: %~1
shift
goto parse_args

:show_help
echo PS5 Firmware 13.00 setup.bat Staging ^& Verification Tool
echo.
echo Options:
echo   -t, --target ^<path^>    Target USB drive root or staging folder (default: .\ps5_usb_stage)
echo   -a, --archive ^<file^>   Local AIO.zip or ps5-1300-usb-stage.zip archive path
echo   -c, --check            Verify target files and SHA256SUMS.txt without copying
echo   -n, --dry-run          Preview operations without writing files
echo   -f, --force            Overwrite existing files without prompting
echo       --skip-sha         Skip SHA-256 verification
echo       --auto-fetch       Download latest AIO.zip ^& SHA256SUMS.txt via GitHub API if missing
echo       --no-prompt        Run non-interactively
echo   -h, --help             Show this help message
exit /b 0

:args_done
if "%NO_PROMPT%"=="1" goto run_action

:menu_loop
cls
echo ============================================================================
echo   PS5 Firmware 13.00 Bundle - Unified Staging ^& Control Center (setup.bat)
echo ============================================================================
echo   Target      : %TARGET_DIR%
echo   Archive     : %ARCHIVE_PATH%
echo   Action Mode : %MODE%
echo   Toggles     : Force=%FORCE_OVERWRITE% ^| DryRun=%DRY_RUN% ^| SkipSHA=%SKIP_SHA% ^| AutoFetch=%AUTO_FETCH%
echo ============================================================================
echo   [P1] One-Key USB Prep + Verify (First Removable USB Drive)
echo   [P2] One-Key Local Folder Stage (.\ps5_usb_stage)
echo   [1]  Run Selected Action Now
echo   [2]  Set Target Path
echo   [3]  Set Archive Path (AIO.zip / ps5-1300-usb-stage.zip)
echo   [4]  Toggle Force Overwrite (%FORCE_OVERWRITE%)
echo   [5]  Toggle Dry-Run (%DRY_RUN%)
echo   [6]  Toggle Skip SHA-256 (%SKIP_SHA%)
echo   [7]  Toggle Auto-Fetch Latest Release (%AUTO_FETCH%)
echo   [8]  Verify Only (-c Check Mode)
echo   [Q]  Quit
echo ============================================================================
set "CHOICE="
set /p "CHOICE=Select an option: "

if /I "%CHOICE%"=="P1" (
  call :detect_first_usb
  if errorlevel 1 (
    echo [ERROR] No removable USB drive detected.
    pause
    goto menu_loop
  )
  set "TARGET_DIR=!DETECTED_USB!"
  set "MODE=STAGE"
  goto run_action
)
if /I "%CHOICE%"=="P2" (
  set "TARGET_DIR=.\ps5_usb_stage"
  set "MODE=STAGE"
  goto run_action
)
if "%CHOICE%"=="1" goto run_action
if "%CHOICE%"=="2" (set /p "TARGET_DIR=Enter target path (e.g. E:\ or .\ps5_usb_stage): " & goto menu_loop)
if "%CHOICE%"=="3" (set /p "ARCHIVE_PATH=Enter archive path (e.g. .\AIO.zip): " & goto menu_loop)
if "%CHOICE%"=="4" (if "%FORCE_OVERWRITE%"=="1" (set "FORCE_OVERWRITE=0") else (set "FORCE_OVERWRITE=1") & goto menu_loop)
if "%CHOICE%"=="5" (if "%DRY_RUN%"=="1" (set "DRY_RUN=0") else (set "DRY_RUN=1") & goto menu_loop)
if "%CHOICE%"=="6" (if "%SKIP_SHA%"=="1" (set "SKIP_SHA=0") else (set "SKIP_SHA=1") & goto menu_loop)
if "%CHOICE%"=="7" (if "%AUTO_FETCH%"=="1" (set "AUTO_FETCH=0") else (set "AUTO_FETCH=1") & goto menu_loop)
if "%CHOICE%"=="8" (set "MODE=CHECK" & goto run_action)
if /I "%CHOICE%"=="Q" exit /b 0
goto menu_loop

:detect_first_usb
set "DETECTED_USB="
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "$d = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' | Select-Object -First 1 -ExpandProperty DeviceID; if ($d) { Write-Output ($d + '\') }"`) do (
  set "DETECTED_USB=%%D"
)
if not defined DETECTED_USB exit /b 1
exit /b 0

:run_action
if /I "%MODE%"=="CHECK" goto do_check

echo [INFO] Preparing staging directory and target: %TARGET_DIR%

if not defined ARCHIVE_PATH (
  if exist ".\AIO.zip" (
    set "ARCHIVE_PATH=.\AIO.zip"
  ) else if exist ".\ps5-1300-usb-stage.zip" (
    set "ARCHIVE_PATH=.\ps5-1300-usb-stage.zip"
  )
)

if not defined ARCHIVE_PATH if "%AUTO_FETCH%"=="1" (
  echo [INFO] Auto-fetching latest AIO.zip and SHA256SUMS.txt from GitHub releases...
  if "%DRY_RUN%"=="0" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$rel = Invoke-RestMethod -Headers @{'User-Agent'='ps5-1300-setup'} 'https://api.github.com/repos/iTzChewii/ps5-1300-aio/releases/latest'; $aio = $rel.assets | Where-Object { $_.name -eq 'AIO.zip' } | Select-Object -First 1; $sha = $rel.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1; if (-not $aio) { throw 'AIO.zip asset not found' }; Invoke-WebRequest -Uri $aio.browser_download_url -OutFile '.\AIO.zip'; if ($sha) { Invoke-WebRequest -Uri $sha.browser_download_url -OutFile '.\SHA256SUMS.txt' }"
    if errorlevel 1 (
      echo [ERROR] Auto-fetch failed. Provide a local archive via -a or place AIO.zip next to setup.bat.
      if "%NO_PROMPT%"=="0" pause
      exit /b 1
    )
    set "ARCHIVE_PATH=.\AIO.zip"
  ) else (
    echo [DRY-RUN] Would download latest AIO.zip and SHA256SUMS.txt.
  )
)

if not defined ARCHIVE_PATH (
  echo [ERROR] No archive found. Place AIO.zip or ps5-1300-usb-stage.zip in the current folder or pass -a ^<archive^>.
  if "%NO_PROMPT%"=="0" pause
  exit /b 1
)

if not exist "%ARCHIVE_PATH%" (
  echo [ERROR] Archive does not exist: %ARCHIVE_PATH%
  if "%NO_PROMPT%"=="0" pause
  exit /b 1
)

if "%SKIP_SHA%"=="0" if exist ".\SHA256SUMS.txt" (
  echo [INFO] Verifying SHA-256 checksums against .\SHA256SUMS.txt...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$lines = Get-Content '.\SHA256SUMS.txt'; foreach ($line in $lines) { if ([string]::IsNullOrWhiteSpace($line)) { continue }; $parts = $line -split '\s+\*?', 2; if ($parts.Count -lt 2) { continue }; $expected = $parts[0].Trim().ToLower(); $relFile = $parts[1].Trim() -replace '/', '\'; $fullFile = Join-Path (Get-Location) $relFile; if (Test-Path $fullFile) { $actual = (Get-FileHash -Algorithm SHA256 -Path $fullFile).Hash.ToLower(); if ($actual -ne $expected) { Write-Error ('SHA-256 mismatch for ' + $relFile); exit 1 } } }"
  if errorlevel 1 (
    echo [ERROR] SHA-256 verification failed.
    if "%NO_PROMPT%"=="0" pause
    exit /b 1
  )
  echo [OK] Checksum verification passed.
)

set "WORK_STAGE=%TEMP%\ps5_1300_stage_work"
if "%DRY_RUN%"=="0" (
  if exist "%WORK_STAGE%" rmdir /s /q "%WORK_STAGE%"
  mkdir "%WORK_STAGE%"
  mkdir "%WORK_STAGE%\ps5_autoloader"
  mkdir "%WORK_STAGE%\homebrew\PPSA99000"

  echo [INFO] Extracting %ARCHIVE_PATH%...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%ARCHIVE_PATH%' -DestinationPath '%WORK_STAGE%' -Force"
  if errorlevel 1 (
    echo [ERROR] Failed to extract archive: %ARCHIVE_PATH%
    if "%NO_PROMPT%"=="0" pause
    exit /b 1
  )

  if exist ".\templates\autoload.txt" (
    copy /y ".\templates\autoload.txt" "%WORK_STAGE%\ps5_autoloader\autoload.txt" >nul
  )

  if not exist "%WORK_STAGE%\ps5_autoloader\autoload.txt" (
    > "%WORK_STAGE%\ps5_autoloader\autoload.txt" (
      echo kstuff.elf
      echo OnionHEN.elf
      echo shadowmountplus.elf
      echo nanodns.elf
      echo pldmgr.elf
      echo webkit-autoloader-installer.elf
      echo ps5upload.elf
      echo dumpforge.elf
      echo garlic-savemgr.elf
      echo patch-bundle-loader-prospero.elf
      echo neo-manager.elf
    )
  )

  if exist ".\templates\shadowmount_config.ini" (
    copy /y ".\templates\shadowmount_config.ini" "%WORK_STAGE%\shadowmount_config.ini" >nul
  )

  powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = '%WORK_STAGE%\ps5_autoloader\autoload.txt'; if (Test-Path $p) { $t = [System.IO.File]::ReadAllText($p) -replace \"`r`n\", \"`n\"; [System.IO.File]::WriteAllText($p, $t, [System.Text.UTF8Encoding]::new($false)) }"

  if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"

  set "ROBOCOPY_FLAGS=/E /NFL /NDL /NJH /NJS /NP"
  if "%FORCE_OVERWRITE%"=="0" set "ROBOCOPY_FLAGS=%ROBOCOPY_FLAGS% /XO"

  robocopy "%WORK_STAGE%" "%TARGET_DIR%" %ROBOCOPY_FLAGS% >nul
  set "RC=%ERRORLEVEL%"
  if !RC! GEQ 8 (
    echo [ERROR] Robocopy failed with exit code !RC!.
    if "%NO_PROMPT%"=="0" pause
    exit /b 1
  )
  echo [OK] Staged bundle to %TARGET_DIR% (robocopy exit !RC!).
) else (
  echo [DRY-RUN] Would extract '%ARCHIVE_PATH%', ensure LF autoload.txt (including patch-bundle-loader-prospero.elf and neo-manager.elf), and sync to '%TARGET_DIR%'.
)

goto do_check

:do_check
echo ============================================================================
echo   Verifying Target Layout: %TARGET_DIR%
echo ============================================================================
set "MISSING=0"
set "REQ_FILES=ps5_autoloader\autoload.txt kstuff.elf OnionHEN.elf shadowmountplus.elf nanodns.elf pldmgr.elf webkit-autoloader-installer.elf ps5upload.elf dumpforge.elf garlic-savemgr.elf patch-bundle-loader-prospero.elf neo-manager.elf"

for %%F in (%REQ_FILES%) do (
  if exist "%TARGET_DIR%\%%F" (
    echo   [OK]   %%F
  ) else (
    echo   [MISS] %%F
    set /a MISSING+=1
  )
)

if exist "%TARGET_DIR%\ps5_autoloader\autoload.txt" (
  findstr /I /C:"patch-bundle-loader-prospero.elf" "%TARGET_DIR%\ps5_autoloader\autoload.txt" >nul || echo   [WARN] patch-bundle-loader-prospero.elf missing from autoload.txt
  findstr /I /C:"neo-manager.elf" "%TARGET_DIR%\ps5_autoloader\autoload.txt" >nul || echo   [WARN] neo-manager.elf missing from autoload.txt
)

echo ============================================================================
if "%MISSING%"=="0" (
  echo [SUCCESS] All required PS5 FW 13.00 staging files are present in %TARGET_DIR%.
) else (
  echo [WARN] %MISSING% expected item(s) missing in %TARGET_DIR%.
)
if "%NO_PROMPT%"=="0" pause
exit /b 0
