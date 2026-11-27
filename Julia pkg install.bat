@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "SCRIPT_NAME=%~n0"
set "SCRIPT_PATH=%~dp0%SCRIPT_NAME%.jl"
set "RC=1"
if not defined JULIA_EXE set "JULIA_EXE=julia.exe"
if not exist "%SCRIPT_PATH%" (
    echo [ERROR] Julia script not found: "%SCRIPT_PATH%"
    goto :finish
)
"%JULIA_EXE%" --version
if errorlevel 1 (
    echo [ERROR] Julia not found or cannot run.
    echo Set JULIA_EXE to the full path of julia.exe.
    goto :finish
)
pushd "%~dp0"
if errorlevel 1 goto :finish
echo [RUN] "%SCRIPT_PATH%"
"%JULIA_EXE%" "%SCRIPT_PATH%" %*
set "RC=%ERRORLEVEL%"
popd
:finish
echo.
echo [INFO] Julia exit code: %RC%
pause
exit /b %RC%
