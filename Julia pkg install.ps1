$ErrorActionPreference = 'Stop'
$steps = @(
    'julia pkg install_01-essential.ps1'
    'julia pkg install_02-dataformat.ps1'
    'julia pkg install_03-data visualization.ps1'
    'julia pkg install_04-numerical.ps1'
    'julia pkg install_05-languages.ps1'
    'julia pkg install_10-etc.ps1'
)
$rc = 0
foreach ($step in $steps) {
    try {
        & (Join-Path $PSScriptRoot $step) @args
        if ($LASTEXITCODE -ne 0) { $rc = 1 }
    } catch {
        Write-Host "[ERROR] $step : $_"
        $rc = 1
    }
}
Write-Host "[INFO] Overall exit code: $rc"
exit $rc
