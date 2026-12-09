@echo off
setlocal EnableExtensions DisableDelayedExpansion

rem Require an elevated administrator session.
powershell.exe -NoProfile -NonInteractive -Command "if ((New-Object Security.Principal.WindowsPrincipal -ArgumentList ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { exit 0 } else { exit 1 }"
if errorlevel 1 (
    echo [ERROR] Administrator privileges are required.
    echo [INFO] Please run this script as administrator.
    pause
    exit /b 1
)

set "BASE_NAME=%~n0"
set "BASE_NAME=%BASE_NAME:~0,-4%"
set "PS1_SCRIPT=%~dp0%BASE_NAME%.ps1"
if not exist "%PS1_SCRIPT%" (
    echo [ERROR] PowerShell script not found: "%PS1_SCRIPT%"
    pause
    exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS1_SCRIPT%" %*
set "RC=%ERRORLEVEL%"
if not defined JULIA_INSTALL_NO_PAUSE pause
exit /b %RC%
