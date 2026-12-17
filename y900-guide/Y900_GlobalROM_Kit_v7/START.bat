@echo off
rem Y900 Global ROM Kit v7 - START (one-click window)
if not exist "%~dp0scripts\oneclick.ps1" goto nokit
start "" "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0scripts\oneclick.ps1" %*
exit /b 0
:nokit
echo.
echo   Files are missing. Extract the whole ZIP to C:\Y900Kit first,
echo   then run START.bat in that folder.
echo.
pause
exit /b 2
