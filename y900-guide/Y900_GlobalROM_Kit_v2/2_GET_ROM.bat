@echo off
rem Y900 Global ROM Kit v2 - 2_GET_ROM
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\get_rom.ps1"
if errorlevel 1 if not errorlevel 2 pause
