@echo off
setlocal
rem Y900 Global ROM Kit v3 - 4_RUN_LAPISWITCH
rem exit code: 0 = OK, 2 = stopped with a message, 1 = unexpected error (pause only on 1)
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_lapiswitch.ps1"
set RC=%errorlevel%
if "%RC%"=="1" pause
exit /b %RC%
