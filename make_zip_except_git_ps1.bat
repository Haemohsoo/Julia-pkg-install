@echo off
setlocal
call :make_zip_except_git
set "RC=%ERRORLEVEL%"
echo.
if not "%RC%"=="0" echo [ERROR] Exit code: %RC%
pause
exit /b %RC%

:make_zip_except_git
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0make_zip_except_git.ps1"
exit /b %ERRORLEVEL%
