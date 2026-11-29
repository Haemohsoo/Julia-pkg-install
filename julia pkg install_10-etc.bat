@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "JULIA_INSTALL_SCRIPT=%~dp0%~n0.jl"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0julia_install_logging.ps1" %*
set "RC=%ERRORLEVEL%"
if not defined JULIA_INSTALL_NO_PAUSE pause
exit /b %RC%
