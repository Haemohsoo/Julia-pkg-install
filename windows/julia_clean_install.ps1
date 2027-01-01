$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
$depot = Join-Path $JULIA_INSTALL_PATH '.Julia'
if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Close all Julia processes first.' }
foreach ($name in @('packages','artifacts','compiled','environments')) {
    $path = Join-Path $depot $name
    if ((Test-Path -LiteralPath $path) -and @(Get-ChildItem -LiteralPath $path -Force).Count -gt 0) {
        throw "Existing cache/environment: $path. Clean launcher never deletes files. For interrupted installs use the transactional launcher."
    }
}
if ((Read-Host "Type INSTALL to initialize $depot and install packages") -cne 'INSTALL') { exit 1 }
$env:JULIA_INSTALL_MODE = 'SAFE'
& (Join-Path $PSScriptRoot 'julia_pkg_transactional_install.ps1') --apply
exit $LASTEXITCODE
