@echo off
title Lock Screen Wallpaper Setup
setlocal

rem Delayed expansion is deliberately OFF so paths containing ! stay intact.
rem %IMG% is never expanded inside a parenthesised block, because cmd expands
rem variables before matching brackets and a filename with round brackets
rem would close the block early.
rem Conversion uses WIC (PresentationCore) rather than GDI+, because GDI+
rem cannot decode WebP or AVIF and reports failures as OutOfMemoryException.
rem Many files downloaded from the web are WebP with a .png extension.

set "KEY=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP"
set "POL=HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization"
set "CDM=HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
set "DEST=C:\ProgramData\LockScreen"
set "FINAL=C:\ProgramData\LockScreen\lockscreen.jpg"

if not defined PUBLIC set "PUBLIC=%TEMP%"
set "HANDOFF=%PUBLIC%\_lockscreen_input.tmp"

if /i "%~1"=="elevated" goto :apply

rem ---------------- input stage, still unelevated ----------------
echo.
echo ==========================================
echo    Windows Lock Screen Wallpaper Setup
echo ==========================================
echo.

set "IMG=%~1"
if not "%IMG%"=="" goto :gotpath

echo Drag an image file into this window, then press Enter.
echo You can also paste a path, or type reset to restore the default.
echo.
set /p "IMG=Path: "

:gotpath
if not defined IMG goto :noinput
set IMG=%IMG:"=%
if not defined IMG goto :noinput

if /i "%IMG%"=="reset" goto :stash

if exist "%IMG%" goto :resolve
echo.
echo [ERROR] File not found: "%IMG%"
goto :end

:resolve
for %%F in ("%IMG%") do set "IMG=%%~fF"

set "EXT="
for %%F in ("%IMG%") do set "EXT=%%~xF"
set "VALID="
for %%E in (.jpg .jpeg .jfif .png .bmp .webp .avif .heic .gif .tif .tiff) do if /i "%EXT%"=="%%E" set "VALID=1"
if defined VALID goto :stash
echo.
echo [ERROR] Unsupported extension: "%EXT%"
goto :end

:stash
>"%HANDOFF%" echo "%IMG%"

net session >nul 2>&1
if %errorlevel% equ 0 goto :apply

echo.
echo Requesting administrator privileges...
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList 'elevated' -Verb RunAs"
exit /b

rem ---------------- apply stage, elevated ----------------
:apply
set "IMG="
if not exist "%HANDOFF%" goto :nohandoff
for /f "usebackq delims=" %%A in ("%HANDOFF%") do set "IMG=%%~A"
del /q "%HANDOFF%" >nul 2>&1
if defined IMG goto :haveimg

:nohandoff
echo [ERROR] Could not read the path handed over from the first window.
goto :end

:haveimg
if /i "%IMG%"=="reset" goto :reset

if exist "%IMG%" goto :doapply
echo [ERROR] File no longer available: "%IMG%"
goto :end

:doapply
if not exist "%DEST%" mkdir "%DEST%"
del /q "%DEST%\lockscreen.*" >nul 2>&1

rem Paths reach PowerShell through the environment, never the command line.
set "SRC=%IMG%"
set "DST=%FINAL%"
powershell -NoProfile -Command "try { Add-Type -AssemblyName PresentationCore; $d=[System.Windows.Media.Imaging.BitmapDecoder]::Create((New-Object System.Uri($env:SRC)),'None','OnLoad'); $f=$d.Frames[0]; Write-Host ('    source: ' + $f.PixelWidth + 'x' + $f.PixelHeight + ' ' + $f.Format); $img=New-Object System.Windows.Media.Imaging.FormatConvertedBitmap($f,[System.Windows.Media.PixelFormats]::Bgr24,$null,0); if ($img.PixelWidth -gt 3840) { $s=3840/$img.PixelWidth; $img=New-Object System.Windows.Media.Imaging.TransformedBitmap($img,(New-Object System.Windows.Media.ScaleTransform($s,$s))); Write-Host ('    scaled to ' + [int]$img.PixelWidth + 'x' + [int]$img.PixelHeight) }; $e=New-Object System.Windows.Media.Imaging.JpegBitmapEncoder; $e.QualityLevel=92; $e.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($img)); $fs=[System.IO.File]::Create($env:DST); $e.Save($fs); $fs.Close() } catch { Write-Host ('    decode failed: ' + $_.Exception.Message); exit 1 }"

if exist "%FINAL%" goto :converted
echo [ERROR] Could not decode this image. Open it in Paint and save as JPEG, then retry.
goto :end

:converted
echo [1/3] Image converted to %FINAL%

reg add "%KEY%" /v LockScreenImagePath   /t REG_SZ    /d "%FINAL%" /f >nul
reg add "%KEY%" /v LockScreenImageUrl    /t REG_SZ    /d "%FINAL%" /f >nul
reg add "%KEY%" /v LockScreenImageStatus /t REG_DWORD /d 1         /f >nul
reg add "%POL%" /v LockScreenImage       /t REG_SZ    /d "%FINAL%" /f >nul
echo [2/3] Registry values written

reg add "%CDM%" /v RotatingLockScreenEnabled        /t REG_DWORD /d 0 /f >nul
reg add "%CDM%" /v RotatingLockScreenOverlayEnabled /t REG_DWORD /d 0 /f >nul
reg add "%CDM%" /v SubscribedContent-338387Enabled  /t REG_DWORD /d 0 /f >nul
echo [3/3] Windows Spotlight disabled

echo.
echo Done. Sign out and back in, or reboot, to apply.
goto :end

:reset
echo Restoring default lock screen...
reg delete "%KEY%" /f >nul 2>&1
reg delete "%POL%" /v LockScreenImage /f >nul 2>&1
reg add "%CDM%" /v RotatingLockScreenEnabled /t REG_DWORD /d 1 /f >nul 2>&1
if exist "%DEST%" rd /s /q "%DEST%" >nul 2>&1
echo Restored. Please reboot.
goto :end

:noinput
echo.
echo [ERROR] No input.

:end
echo.
pause
endlocal