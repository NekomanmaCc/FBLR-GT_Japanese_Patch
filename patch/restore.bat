@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0apply_jp_patch.ps1" -GameDir "%~dp0." -Restore
pause
