$ErrorActionPreference = 'Stop'

# Require an elevated administrator session.
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[ERROR] Administrator privileges are required." -ForegroundColor Red
    Write-Host "[INFO] Please run this script as administrator."
    [void](Read-Host "Press Enter to exit")
    exit 1
}

$env:JULIA_INSTALL_SCRIPT = Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) 'common') (([IO.Path]::GetFileNameWithoutExtension($PSCommandPath)) + '.jl')
& (Join-Path $PSScriptRoot 'julia_install_logging.ps1') @args
exit $LASTEXITCODE
