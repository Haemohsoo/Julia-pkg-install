@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "JULIA_INSTALL_NO_PAUSE=1"
set "RC=0"
call "%~dp0julia pkg install_01-essential.bat" %*
if errorlevel 1 set "RC=1"
call "%~dp0julia pkg install_02-dataformat.bat" %*
if errorlevel 1 set "RC=1"
call "%~dp0julia pkg install_03-data visualization.bat" %*
if errorlevel 1 set "RC=1"
call "%~dp0julia pkg install_04-numerical.bat" %*
if errorlevel 1 set "RC=1"
call "%~dp0julia pkg install_05-languages.bat" %*
if errorlevel 1 set "RC=1"
call "%~dp0julia pkg install_10-etc.bat" %*
if errorlevel 1 set "RC=1"
echo [INFO] Overall exit code: %RC%
pause
exit /b %RC%
