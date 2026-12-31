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
:: Built-in PowerShell is used only to detect the drive type, to tell a
:: symlink/junction/hardlink (including a broken symlink, which a plain
:: "if exist" cannot see) from a real file, and to compare autorun.inf
:: line by line. Nothing is downloaded and nothing leaves the machine.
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

:: 3. Refuse to touch an existing real "Android" FOLDER, a FOLDER named
::    autorun.inf or .autorun.ico, and symlinks/junctions named Android
::    or autorun.inf (writing through a link would modify its target
::    somewhere else).
if exist "Android\" (
    echo [ERROR] A real "Android" folder already exists here.
    echo         This script will not delete or hide it. Delete or rename
    echo         that folder yourself first, then run this script again.
    echo.
    popd
    pause
    exit /b 1
)
if exist "autorun.inf\" (
    echo [ERROR] A folder named "autorun.inf" already exists here.
    echo         This script will not delete or overwrite it. Delete or
    echo         rename that folder yourself first, then run this script again.
    echo.
    popd
    pause
    exit /b 1
)
if exist ".autorun.ico\" (
    echo [ERROR] A folder named ".autorun.ico" already exists here, so the
    echo         drive icon cannot be that file. Delete or rename that
    echo         folder yourself first, put the real .autorun.ico file here,
    echo         then run this script again.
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

:: 4b. Optional items are only hidden when they are real files/folders.
::     A symlink/junction/hardlink among them is skipped (attrib would
::     change its target), and the skip is named in the confirmation.
set "SKIP_SVI=0"
set "SKIP_AUTORUN_ICO=0"
set "SKIP_DOT_AUTORUN_ICO=0"
set "SKIP_CM0013=0"
call :IsLink "System Volume Information"
if not errorlevel 1 set "SKIP_SVI=1"
call :IsLink "autorun.ico"
if not errorlevel 1 set "SKIP_AUTORUN_ICO=1"
call :IsLink ".autorun.ico"
if not errorlevel 1 set "SKIP_DOT_AUTORUN_ICO=1"
call :IsLink ".cm0013"
if not errorlevel 1 set "SKIP_CM0013=1"

:: 5. Final confirmation, always (even with no warnings above). It
::    names every item that will change, including the optional ones.
echo.
echo This will, in this folder:
echo   - create/replace "Android" (empty file, Hidden+System)
echo   - write "autorun.inf" (icon .autorun.ico, label Files, Hidden+System)
echo   - set Hidden+System on each of these if present here:
echo       "System Volume Information", "autorun.ico", ".autorun.ico",
echo       ".cm0013"
if "%SKIP_SVI%"=="1" echo   - SKIP "System Volume Information": it is a link, left untouched
if "%SKIP_AUTORUN_ICO%"=="1" echo   - SKIP "autorun.ico": it is a link, left untouched
if "%SKIP_DOT_AUTORUN_ICO%"=="1" echo   - SKIP ".autorun.ico": it is a link, left untouched
if "%SKIP_CM0013%"=="1" echo   - SKIP ".cm0013": it is a link, left untouched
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
if "%SKIP_SVI%"=="0" if exist "System Volume Information" (
    attrib +h +s "System Volume Information" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on "System Volume Information".
)
if "%SKIP_AUTORUN_ICO%"=="0" if exist "autorun.ico" (
    attrib +h +s "autorun.ico" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on "autorun.ico".
)
if "%SKIP_DOT_AUTORUN_ICO%"=="0" if exist ".autorun.ico" (
    attrib +h +s ".autorun.ico" >nul 2>&1
    if errorlevel 1 echo [WARN] Could not set Hidden+System on ".autorun.ico".
)
if "%SKIP_CM0013%"=="0" if exist ".cm0013" (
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
timeout /t 5 2>nul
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
:: :IsLink  [file name]
:: Returns errorlevel 0 if the item is a symlink, junction or hardlink
:: (including a BROKEN symlink, which "if exist" reports as missing, so
:: writing would silently create/truncate the link target elsewhere),
:: and errorlevel 1 if it is a real file/folder or does not exist.
:: PowerShell Get-Item -Force sees the link itself without following it.
:: If PowerShell gives no answer, fall back to the batch attribute flag
:: (which cannot see a broken symlink - the safe direction for the two
:: core files is still refusal only when a link is proven, so this
:: fallback is documented rather than silently trusted).
:: ============================================================================
:IsLink
set "CHK_NAME=%~1"
set "CHK_RESULT="
for /f "delims=" %%R in ('powershell -NoProfile -Command "try { $i=Get-Item -LiteralPath $env:CHK_NAME -Force -ErrorAction Stop; if(($i.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 -or $i.LinkType){ 'LINK' } else { 'REAL' } } catch [System.Management.Automation.ItemNotFoundException] { 'ABSENT' } catch { 'ERROR' }" 2^>nul') do set "CHK_RESULT=%%R"
if "%CHK_RESULT%"=="LINK" exit /b 0
if "%CHK_RESULT%"=="REAL" exit /b 1
if "%CHK_RESULT%"=="ABSENT" exit /b 1
if not exist "%~1" exit /b 1
set "ATTR="
for %%F in ("%~1") do set "ATTR=%%~aF"
if "%ATTR%"=="%ATTR:l=%" exit /b 1
exit /b 0

:: ============================================================================
:: :CheckNotLink  [file name]
:: Returns errorlevel 1 (with a message) if the item is a link, so
:: writes never go through a link to its target.
:: ============================================================================
:CheckNotLink
call :IsLink "%~1"
if errorlevel 1 exit /b 0
echo [ERROR] "%~1" is a symlink/junction/hardlink. This script will not
echo         write through a link. Remove the link yourself first, then retry.
exit /b 1

:: ============================================================================
:: :IsOwnAutorun
:: Returns errorlevel 0 only if autorun.inf is EXACTLY the three lines
:: this script writes, in this order, with no extra or blank lines
:: (Get-Content counts blank lines, unlike for /f). Any difference -
:: including a label you edited by hand - makes it a foreign file,
:: which is then only overwritten after confirmation with a backup.
:: ============================================================================
:IsOwnAutorun
if not exist "autorun.inf" exit /b 1
powershell -NoProfile -Command "try { $l=@(Get-Content -LiteralPath 'autorun.inf' -ErrorAction Stop); if($l.Count -eq 3 -and $l[0] -eq '[autorun]' -and $l[1] -eq 'icon  = .autorun.ico' -and $l[2] -eq 'label = Files'){ exit 0 }; exit 1 } catch { exit 1 }"
exit /b %ERRORLEVEL%

:: ============================================================================
:: :MakeBackup  [file name]
:: Copies the file to "<name>.bak" (or .bak1, .bak2, ... if taken).
:: The original is NOT modified. Returns errorlevel 1 if the copy failed.
:: ============================================================================
:MakeBackup
set "BAK=%~1.bak"
set /a BAKN=0
:MakeBackupFind
rem A backup name that is a (possibly broken) link would send the copy
rem to the link target; skip such names like taken ones.
call :IsLink "%BAK%"
if not errorlevel 1 goto :MakeBackupNext
if not exist "%BAK%" goto :MakeBackupCopy
:MakeBackupNext
set /a BAKN+=1
set "BAK=%~1.bak%BAKN%"
goto :MakeBackupFind
:MakeBackupCopy
copy /b /y "%~1" "%BAK%" >nul 2>&1
if errorlevel 1 exit /b 1
echo [ OK ] Backup saved as "%BAK%".
exit /b 0
