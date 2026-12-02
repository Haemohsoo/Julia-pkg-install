$ErrorActionPreference = 'Stop'
# Restore missing direct dependencies using the existing category installers.
$env:JULIA_INSTALL_RECOVERY = '1'
& (Join-Path $PSScriptRoot 'Julia pkg install.ps1') @args
$installExit = $LASTEXITCODE
Write-Host '[RECOVERY] Final global precompile and import checks'
$julia = Get-Command julia.exe -ErrorAction SilentlyContinue
if (-not $julia) { Write-Warning 'Julia not on PATH; run julia_pkg_recovery_verify.jl separately'; exit 1 }
& $julia.Source --startup-file=no (Join-Path $PSScriptRoot 'julia_pkg_recovery_verify.jl')
$verifyExit = $LASTEXITCODE
if ($installExit -ne 0 -or $verifyExit -ne 0) { exit 1 }
exit 0
