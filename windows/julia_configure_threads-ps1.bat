@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0julia_configure_threads.ps1" %*
exit /b %errorlevel%
