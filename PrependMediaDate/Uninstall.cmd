@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Uninstall.ps1"
if errorlevel 1 (
    echo Uninstallation failed. See the error above.
    pause
    exit /b 1
)
echo Uninstallation complete. You can close this window.
pause
