@echo off
REM Starts CrapCleaner. Admin rights are requested via UAC when needed.
REM Parameters are passed through, e.g.:  Start-CrapCleaner.bat -Modules config -Analyze
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0CrapCleaner.ps1" %*
if errorlevel 1 pause
