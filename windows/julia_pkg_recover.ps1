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

# Restore missing direct dependencies using the existing category installers.
$env:JULIA_INSTALL_RECOVERY = '1'
& (Join-Path $PSScriptRoot 'Julia pkg install_all.ps1') @args
$installExit = $LASTEXITCODE
Write-Host '[RECOVERY] Final global precompile and import checks'
$env:JULIA_INSTALL_SCRIPT = Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) 'common') 'julia_pkg_recovery_verify.jl'
& (Join-Path $PSScriptRoot 'julia_install_logging.ps1')
$verifyExit = $LASTEXITCODE
if ($installExit -ne 0 -or $verifyExit -ne 0) { exit 1 }
exit 0
