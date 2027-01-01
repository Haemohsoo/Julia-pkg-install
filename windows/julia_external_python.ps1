# Process-only configuration; persisted selection is written by the verification tool.
. (Join-Path $PSScriptRoot 'winpython_common.ps1')
function Initialize-JuliaExternalPython {
    param([string]$Root,[string]$Depot,[switch]$Reselect)
    $items = @(Get-WinPythonInstallations -Root $Root | Where-Object Type -eq 'NORMAL')
    if (!$items.Count) { throw 'No NORMAL WinPython installation found.' }
    $config = Join-Path $Depot 'config\external-python.txt'
    $selected = $null
    if (!$Reselect -and (Test-Path -LiteralPath $config)) {
        $saved = (Get-Content -LiteralPath $config -Raw).Trim()
        $selected = $items | Where-Object Python -eq $saved | Select-Object -First 1
    }
    if (!$selected) {
        for ($i=0; $i -lt $items.Count; $i++) { Write-Host "[$($i+1)] $($items[$i].Python)" }
        $n=0
        if (!( [int]::TryParse((Read-Host 'Select NORMAL WinPython (0 cancels)'),[ref]$n)) -or $n -lt 1 -or $n -gt $items.Count) { throw 'Python selection cancelled or invalid.' }
        $selected=$items[$n-1]
    }
    $env:PYTHONNOUSERSITE='1'
    $env:JULIA_CONDAPKG_BACKEND='Null'
    $env:JULIA_PYTHONCALL_EXE=$selected.Python
    $env:JULIA_INSTALL_WINPYTHON_EXE=$selected.Python
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $selected.Python -c 'import sys,struct,numpy,matplotlib; assert struct.calcsize(chr(80))==8; print(sys.executable, sys.version, numpy.__version__, matplotlib.__version__)'
        $pythonRC = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previousPreference }
    Write-Host "[PYTHON VALIDATION EXIT] $pythonRC"
    if ($pythonRC -ne 0) { throw 'WinPython validation failed. Install missing dependencies in the selected WinPython; no Conda fallback.' }
}
