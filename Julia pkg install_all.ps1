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

$steps = @(
    'julia pkg install_01-essential.ps1'
    'julia pkg install_02-dataformat.ps1'
    'julia pkg install_03-languages1.ps1'
    'julia pkg install_04-data visualization.ps1'
    'julia pkg install_05-numerical.ps1'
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
