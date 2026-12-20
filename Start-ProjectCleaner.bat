@echo off
REM Starts ProjectCleaner (deletes bin, obj, .vs, .idea ... in repositories). No admin rights needed.
REM Drag a folder onto this file = clean only that folder.
REM Parameters are passed through, e.g.:  Start-ProjectCleaner.bat -Path "C:\Source\MyRepo" -Analyze
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ProjectCleaner.ps1" -PauseAtEnd %*
if errorlevel 1 pause
