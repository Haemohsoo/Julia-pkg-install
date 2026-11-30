@echo off
setlocal EnableExtensions DisableDelayedExpansion

rem Get base name from batch filename
set "BASE_NAME=%~n0"
set "BASE_NAME=%BASE_NAME:~0,-4%"

rem Generate PowerShell filename
set "PS1_FILENAME=%BASE_NAME%.ps1"
set "PS1_SCRIPT=%~dp0%PS1_FILENAME%"

rem Execute PowerShell script
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS1_SCRIPT%" %*

set "RC=%ERRORLEVEL%"
pause
exit /b %RC%
