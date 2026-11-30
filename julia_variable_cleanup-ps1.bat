@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "BASE_NAME=%~n0"
set "BASE_NAME=%BASE_NAME:~0,-4%"
set "PS1_FILENAME=%BASE_NAME%.ps1"
set "PS1_SCRIPT=%~dp0%PS1_FILENAME%"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%PS1_SCRIPT%" %*
set "RC=%ERRORLEVEL%"
if not defined JULIA_INSTALL_NO_PAUSE pause
exit /b %RC%
