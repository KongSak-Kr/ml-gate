@echo off
setlocal
rem Y900 Global ROM Kit v6 - 6_CHECK_BACKUP (read-only)
rem exit code: 0 = OK, 2 = stopped with a message, 1 = unexpected error (pause only on 1)
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\check_backup.ps1"
set RC=%errorlevel%
if "%RC%"=="1" pause
exit /b %RC%
