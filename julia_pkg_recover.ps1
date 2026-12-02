$ErrorActionPreference = 'Stop'
# Restore missing direct dependencies using the existing category installers.
$env:JULIA_INSTALL_RECOVERY = '1'
& (Join-Path $PSScriptRoot 'Julia pkg install.ps1') @args
exit $LASTEXITCODE
