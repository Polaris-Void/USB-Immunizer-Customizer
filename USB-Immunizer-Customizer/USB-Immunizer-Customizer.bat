@echo off
setlocal EnableExtensions DisableDelayedExpansion
title USB Immunizer Customizer
cls

:: ============================================================================
:: USB Immunizer Customizer
:: Creates an empty Hidden+System FILE named "Android" in this folder, so a
:: folder with that name can no longer be created here, and writes an
:: autorun.inf that gives the drive a custom icon (.autorun.ico) and the
:: label "Files".
:: NOTE: this does NOT block the real "System Volume Information" folder.
:: Windows creates that folder itself; if it is present here it is only
:: given Hidden+System attributes. Older versions also created a useless
:: file named "System Volume Information !" - it blocked nothing, so it is
:: no longer created. Delete it manually if an older run left one behind.
:: ============================================================================

:: 1. Check and request Administrator privileges
net session >nul 2>&1
if not errorlevel 1 goto :Elevated
echo [INFO] Requesting Administrator privileges...
powershell -NoProfile -Command "try { Start-Process -FilePath '%~f0' -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 (
    echo [ERROR] Elevation was cancelled or failed. No changes were made.
    pause
    exit /b 1
)
exit /b 0

:Elevated
:: Ensure the working directory is set to the folder where the script is located
cd /d "%~dp0"

echo Running operations in the current directory: "%~dp0"
echo.

:: 2. Safety warnings: drive root, removable drive, icon file present.
::    autorun.inf only takes effect at the root of a drive, and the icon
::    path inside it is relative to that root.
set "WARN=0"
set "DP=%~dp0"
if not "%DP:~3%"=="" (
    echo [WARN] This script is NOT in the root of a drive.
    echo        autorun.inf only works at a drive root, e.g. E:\
    set "WARN=1"
)
set "DRIVE=%~d0"
set "DRIVETYPE="
for /f "delims=" %%D in ('powershell -NoProfile -Command "try { [System.IO.DriveInfo]::new($env:DRIVE + [char]92).DriveType } catch { 0 }" 2^>nul') do set "DRIVETYPE=%%D"
if /i not "%DRIVETYPE%"=="Removable" (
    echo [WARN] This does not look like a removable USB drive ^(detected: %DRIVETYPE%^).
    set "WARN=1"
)
if not exist ".autorun.ico" (
    echo [WARN] ".autorun.ico" was not found next to this script.
    echo        The drive icon will not show until that file is at the drive root.
    set "WARN=1"
)
if "%WARN%"=="1" (
    echo.
    choice /c YN /n /m "Continue anyway? [Y/N]: "
    if errorlevel 2 (
        echo.
        echo Cancelled. No changes were made.
        pause
        exit /b 2
    )
    echo.
)

:: 3. Refuse to touch an existing real "Android" FOLDER. Hiding it and then
::    claiming success would be dishonest; the user must delete or rename
::    that folder first so the placeholder file can take the name.
if exist "Android\" (
    echo [ERROR] A real "Android" folder already exists here.
    echo         This script will not delete or hide it. Delete or rename
    echo         that folder yourself first, then run this script again.
    echo.
    pause
    exit /b 1
)

:: 4. Protect existing files from silent overwrite. A non-empty "Android"
::    file, or an autorun.inf that is not the one this script writes, is
::    only overwritten after confirmation, and a backup copy is kept.
if not exist "Android" goto :AndroidChecked
set "ASIZE=0"
for %%F in ("Android") do set "ASIZE=%%~zF"
if "%ASIZE%"=="0" goto :AndroidChecked
echo [WARN] A non-empty file named "Android" already exists here.
choice /c YN /n /m "Back it up and replace it with the empty placeholder? [Y/N]: "
if errorlevel 2 goto :Cancelled
call :MakeBackup "Android"
if errorlevel 1 goto :BackupFailed
:AndroidChecked
if not exist "autorun.inf" goto :AutorunChecked
findstr /i /c:"label = Files" "autorun.inf" >nul 2>&1
if not errorlevel 1 goto :AutorunChecked
echo [WARN] An existing autorun.inf that this script did not write was found.
choice /c YN /n /m "Back it up and overwrite it? [Y/N]: "
if errorlevel 2 goto :Cancelled
call :MakeBackup "autorun.inf"
if errorlevel 1 goto :BackupFailed
:AutorunChecked

set "FAIL=0"

:: 5. Remove existing attributes of our own files to allow overwriting
if exist "Android" attrib -h -s "Android" >nul 2>&1
if exist "autorun.inf" attrib -h -s "autorun.inf" >nul 2>&1

:: 6. Create the placeholder file and write autorun.inf, checking each step
type nul > "Android" 2>nul
if errorlevel 1 (
    echo [FAIL] Could not create the "Android" placeholder file.
    set /a FAIL+=1
) else (
    echo [ OK ] "Android" placeholder file created.
)

(
echo [autorun]
echo icon  = .autorun.ico
echo label = Files
) > "autorun.inf" 2>nul
findstr /i /c:"label = Files" "autorun.inf" >nul 2>&1
if errorlevel 1 (
    echo [FAIL] Could not write autorun.inf.
    set /a FAIL+=1
) else (
    echo [ OK ] autorun.inf written ^(icon .autorun.ico, label Files^).
)

:: 7. Apply Hidden and System attributes, checking each step
attrib +h +s "Android" >nul 2>&1
if errorlevel 1 (
    echo [FAIL] Could not set Hidden+System on "Android".
    set /a FAIL+=1
)
attrib +h +s "autorun.inf" >nul 2>&1
if errorlevel 1 (
    echo [FAIL] Could not set Hidden+System on autorun.inf.
    set /a FAIL+=1
)

:: Optional: hide these too if present. A failure here (common for the
:: real "System Volume Information" folder) is a warning, not a failure
:: of the core operation, and is reported as such.
if exist "System Volume Information" (
    attrib +h +s "System Volume Information" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on "System Volume Information".
)
if exist "autorun.ico" attrib +h +s "autorun.ico" >nul 2>&1
if exist ".autorun.ico" attrib +h +s ".autorun.ico" >nul 2>&1
if exist ".cm0013" attrib +h +s ".cm0013" >nul 2>&1

echo.
if "%FAIL%"=="0" (
    echo Operations completed successfully.
    echo Note: the real "System Volume Information" folder is not blocked
    echo by this script; Windows may still create it on this drive.
) else (
    echo Operations completed with %FAIL% failed step^(s^). See [FAIL] lines above.
)
echo.

:: 8. Wait for 5 seconds or a keypress, then exit
echo Closing in 5 seconds (or press any key)...
timeout /t 5
if "%FAIL%"=="0" exit /b 0
exit /b 1

:Cancelled
echo.
echo Cancelled. No changes were made.
pause
exit /b 2

:BackupFailed
echo.
echo [ERROR] The backup copy could not be created, so nothing was overwritten.
pause
exit /b 1

:: ============================================================================
:: :MakeBackup  [file name]
:: Copies the file to "<name>.bak" (or .bak1, .bak2, ... if taken) after
:: clearing Hidden+System so the copy is visible. Returns errorlevel 1 if
:: the copy failed. The original file's attributes are left cleared; the
:: caller overwrites it and re-applies attributes afterwards.
:: ============================================================================
:MakeBackup
attrib -h -s "%~1" >nul 2>&1
set "BAK=%~1.bak"
set /a BAKN=0
:MakeBackupFind
if not exist "%BAK%" goto :MakeBackupCopy
set /a BAKN+=1
set "BAK=%~1.bak%BAKN%"
goto :MakeBackupFind
:MakeBackupCopy
copy /y "%~1" "%BAK%" >nul 2>&1
if errorlevel 1 exit /b 1
echo [ OK ] Backup saved as "%BAK%".
exit /b 0
