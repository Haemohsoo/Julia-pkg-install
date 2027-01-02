$ErrorActionPreference = 'Stop'
$selection = ($args -join ',').Trim()
if (-not $selection) {
    Write-Host 'Groups: native, gpu_ml, documentation, plotly_export, mpi'
    Write-Host 'Or enter individual package names from the existing installer.'
    $selection = (Read-Host 'Comma-separated groups/packages (0 cancels)').Trim()
}
if (!$selection -or $selection -eq '0') { exit 0 }
if ($selection -notmatch '^[A-Za-z0-9_, ]+$') { throw 'Invalid selection' }
$env:JULIA_PACKAGE_INSTALL_MODE = 'ON_DEMAND'
$env:JULIA_ON_DEMAND_PACKAGES = $selection
$env:JULIA_INSTALL_MODE = 'SAFE'
& (Join-Path $PSScriptRoot 'julia_pkg_transactional_install.ps1') --apply --no-downgrade
exit $LASTEXITCODE
