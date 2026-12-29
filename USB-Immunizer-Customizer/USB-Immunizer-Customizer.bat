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
:: No administrator rights are requested: writing to your own removable
:: drive root and setting attributes on your own files does not need them.
:: If a step fails for permission reasons it is reported as [FAIL]; only
:: then consider running as administrator yourself.
:: ============================================================================

:: 1. Work in the folder where the script is located.
pushd "%~dp0"
if errorlevel 1 (
    echo [ERROR] Could not switch to the script folder "%~dp0".
    echo         No changes were made.
    pause
    exit /b 1
)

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
if "%WARN%"=="1" echo.

:: 3. Refuse to touch an existing real "Android" FOLDER, and refuse
::    symlinks/junctions named Android or autorun.inf (writing through a
::    link would modify its target somewhere else).
if exist "Android\" (
    echo [ERROR] A real "Android" folder already exists here.
    echo         This script will not delete or hide it. Delete or rename
    echo         that folder yourself first, then run this script again.
    echo.
    popd
    pause
    exit /b 1
)
call :CheckNotLink "Android"
if errorlevel 1 goto :LinkRefused
call :CheckNotLink "autorun.inf"
if errorlevel 1 goto :LinkRefused
goto :LinksOk
:LinkRefused
echo.
popd
pause
exit /b 1
:LinksOk

:: 4. Protect existing files from silent overwrite. A non-empty "Android"
::    file, or an autorun.inf that is not exactly the three lines this
::    script writes, is only overwritten after confirmation, and a backup
::    copy is kept. All questions are asked BEFORE anything is changed,
::    so cancelling here really means no changes were made.
set "NEED_BAK_ANDROID=0"
set "NEED_BAK_AUTORUN=0"
if not exist "Android" goto :AndroidChecked
set "ASIZE=0"
for %%F in ("Android") do set "ASIZE=%%~zF"
if "%ASIZE%"=="0" goto :AndroidChecked
echo [WARN] A non-empty file named "Android" already exists here.
choice /c YN /n /m "Back it up and replace it with the empty placeholder? [Y/N]: "
if not errorlevel 1 goto :Cancelled
if errorlevel 2 goto :Cancelled
set "NEED_BAK_ANDROID=1"
:AndroidChecked
if not exist "autorun.inf" goto :AutorunChecked
call :IsOwnAutorun
if not errorlevel 1 goto :AutorunChecked
echo [WARN] An existing autorun.inf that this script did not write was found.
choice /c YN /n /m "Back it up and overwrite it? [Y/N]: "
if not errorlevel 1 goto :Cancelled
if errorlevel 2 goto :Cancelled
set "NEED_BAK_AUTORUN=1"
:AutorunChecked

:: 5. Final confirmation, always (even with no warnings above).
echo.
echo This will create/replace "Android" (empty, Hidden+System) and
echo "autorun.inf" (icon .autorun.ico, label Files, Hidden+System) here,
echo and set Hidden+System on ".autorun.ico" if present.
choice /c YN /n /m "Continue? [Y/N]: "
if not errorlevel 1 goto :Cancelled
if errorlevel 2 goto :Cancelled
echo.

:: 6. Backups first. The originals are not modified by making a backup;
::    if a backup fails, nothing is overwritten.
if "%NEED_BAK_ANDROID%"=="1" (
    call :MakeBackup "Android"
    if errorlevel 1 goto :BackupFailed
)
if "%NEED_BAK_AUTORUN%"=="1" (
    call :MakeBackup "autorun.inf"
    if errorlevel 1 goto :BackupFailed
)

set "FAIL=0"

:: 7. Remove existing attributes of our own files to allow overwriting
::    (including read-only, which would otherwise block the write).
if exist "Android" attrib -r -h -s "Android" >nul 2>&1
if exist "autorun.inf" attrib -r -h -s "autorun.inf" >nul 2>&1

:: 8. Create the placeholder file and write autorun.inf, verifying the
::    exact three lines afterwards (not just one label line).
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
call :IsOwnAutorun
if errorlevel 1 (
    echo [FAIL] Could not write autorun.inf.
    set /a FAIL+=1
) else (
    echo [ OK ] autorun.inf written ^(icon .autorun.ico, label Files^).
)

:: 9. Apply Hidden and System attributes, checking each step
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

:: Optional: hide these too if present. Failures here are warnings,
:: reported as such, not silent and not core failures.
if exist "System Volume Information" (
    attrib +h +s "System Volume Information" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on "System Volume Information".
)
if exist "autorun.ico" (
    attrib +h +s "autorun.ico" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on "autorun.ico".
)
if exist ".autorun.ico" (
    attrib +h +s ".autorun.ico" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on ".autorun.ico".
)
if exist ".cm0013" (
    rem Pre-existing marker file left by other tools; never created here,
    rem only hidden if already present.
    attrib +h +s ".cm0013" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on ".cm0013".
)

echo.
if "%FAIL%"=="0" (
    echo Operations completed successfully.
    echo Note: the real "System Volume Information" folder is not blocked
    echo by this script; Windows may still create it on this drive.
) else (
    echo Operations completed with %FAIL% failed step^(s^). See [FAIL] lines above.
)
echo.

:: 10. Wait for 5 seconds or a keypress, then exit
echo Closing in 5 seconds (or press any key)...
timeout /t 5
popd
if "%FAIL%"=="0" exit /b 0
exit /b 1

:Cancelled
echo.
echo Cancelled. No changes were made.
popd
pause
exit /b 2

:BackupFailed
echo.
echo [ERROR] A backup copy could not be created, so nothing was overwritten.
echo         Original files are unchanged; a backup file may already exist.
popd
pause
exit /b 1

:: ============================================================================
:: :CheckNotLink  [file name]
:: Returns errorlevel 1 (with a message) if the item is a reparse point
:: (symlink/junction), so writes never go through a link to its target.
:: ============================================================================
:CheckNotLink
if not exist "%~1" exit /b 0
set "ATTR="
for %%F in ("%~1") do set "ATTR=%%~aF"
if "%ATTR%"=="%ATTR:l=%" exit /b 0
echo [ERROR] "%~1" is a symlink/junction. This script will not write
echo         through a link. Remove the link yourself first, then retry.
exit /b 1

:: ============================================================================
:: :IsOwnAutorun
:: Returns errorlevel 0 only if autorun.inf is EXACTLY the three lines
:: this script writes (any extra line makes it a foreign file).
:: ============================================================================
:IsOwnAutorun
if not exist "autorun.inf" exit /b 1
set "LINES=0"
for /f "eol=* delims=" %%L in (autorun.inf) do set /a LINES+=1
if not "%LINES%"=="3" exit /b 1
findstr /x /i /c:"[autorun]" "autorun.inf" >nul 2>&1
if errorlevel 1 exit /b 1
findstr /x /i /c:"icon  = .autorun.ico" "autorun.inf" >nul 2>&1
if errorlevel 1 exit /b 1
findstr /x /i /c:"label = Files" "autorun.inf" >nul 2>&1
if errorlevel 1 exit /b 1
exit /b 0

:: ============================================================================
:: :MakeBackup  [file name]
:: Copies the file to "<name>.bak" (or .bak1, .bak2, ... if taken).
:: The original is NOT modified. Returns errorlevel 1 if the copy failed.
:: ============================================================================
:MakeBackup
set "BAK=%~1.bak"
set /a BAKN=0
:MakeBackupFind
if not exist "%BAK%" goto :MakeBackupCopy
set /a BAKN+=1
set "BAK=%~1.bak%BAKN%"
goto :MakeBackupFind
:MakeBackupCopy
copy /b /y "%~1" "%BAK%" >nul 2>&1
if errorlevel 1 exit /b 1
echo [ OK ] Backup saved as "%BAK%".
exit /b 0
