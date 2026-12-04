@echo off
rem Y900 Global ROM Kit v2 - 5_DIAGNOSE (read-only)
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\diagnose.ps1"
if errorlevel 1 if not errorlevel 2 pause
