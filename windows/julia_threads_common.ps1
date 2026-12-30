. (Join-Path $PSScriptRoot 'winpython_common.ps1')
function Assert-ThreadAdmin {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run as Administrator.' }
}
function Select-ThreadItem($Items, $Property) {
    if ($Items.Count -eq 0) { throw 'No matching installations found.' }
    for ($i=0; $i -lt $Items.Count; $i++) { Write-Host "[$($i+1)] $($Items[$i].$Property)" }
    $choice = 0
    if (-not [int]::TryParse((Read-Host 'Select installation (0 cancels)'),[ref]$choice) -or $choice -lt 1 -or $choice -gt $Items.Count) { throw 'Selection cancelled or invalid.' }
    return $Items[$choice-1]
}
function Select-ThreadJulia {
    $paths = Get-WinPythonPaths
    $items = @(Get-ChildItem -LiteralPath $paths.JULIA_INSTALL_PATH -Directory | ForEach-Object {
        if ($_.Name -match '^Julia-(\d+\.\d+\.\d+)$') {
            $v = [version]$Matches[1]; $exe = Join-Path $_.FullName 'bin\julia.exe'
            if (Test-Path -LiteralPath $exe -PathType Leaf) { [pscustomobject]@{Exe=$exe;Version=$v;Depot=(Join-Path $paths.JULIA_INSTALL_PATH '.Julia')} }
        }
    } | Sort-Object Version -Descending)
    Select-ThreadItem $items 'Exe'
}
