@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0RTX5070-Gamepad.ps1" %*
set "result=%errorlevel%"
if not "%result%"=="0" pause
exit /b %result%
