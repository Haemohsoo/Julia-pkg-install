@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0julia_thread_optimizer.ps1" %*
exit /b %errorlevel%
