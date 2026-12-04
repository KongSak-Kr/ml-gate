@echo off
rem Y900 Global ROM Kit v2 - 3_CHECK_ROM
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\check_rom.ps1"
if errorlevel 1 if not errorlevel 2 pause
