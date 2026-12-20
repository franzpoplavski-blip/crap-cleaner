@echo off
REM Starts the config editor: edit config.json in the browser. No admin rights needed.
REM Quit: click "Done" in the browser or press Enter in this window.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ConfigEditor.ps1" %*
if errorlevel 1 pause
