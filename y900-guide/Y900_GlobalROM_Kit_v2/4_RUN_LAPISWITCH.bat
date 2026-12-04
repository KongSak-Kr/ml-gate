@echo off
rem Y900 Global ROM Kit v2 - 4_RUN_LAPISWITCH
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_lapiswitch.ps1"
if errorlevel 1 if not errorlevel 2 pause
