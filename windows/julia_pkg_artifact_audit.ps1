$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
$env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH '.Julia'
$env:JULIA_PKG_PRECOMPILE_AUTO = '0'
$exe = $env:JULIA_EXE
if (!$exe -or !(Test-Path -LiteralPath $exe)) {
    $items = @(Get-ChildItem -LiteralPath $JULIA_INSTALL_PATH -Directory | ForEach-Object { Join-Path $_.FullName 'bin\julia.exe' } | Where-Object { Test-Path -LiteralPath $_ })
    if (!$items.Count) { throw 'No Julia executable found' }
    for ($i=0; $i -lt $items.Count; $i++) { Write-Host "[$($i+1)] $($items[$i])" }
    $n=0
    if (![int]::TryParse((Read-Host 'Select Julia installation'),[ref]$n) -or $n -lt 1 -or $n -gt $items.Count) { throw 'Invalid selection' }
    $exe=$items[$n-1]
}
& $exe --startup-file=no --history-file=no --threads=1 '--project=@v#.#' (Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_pkg_artifact_audit.jl')
exit $LASTEXITCODE
