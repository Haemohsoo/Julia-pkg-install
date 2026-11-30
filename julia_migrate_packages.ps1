$ErrorActionPreference = 'Stop'
$OLD_JULIA_SERIES = '1.12'
$NEW_JULIA_VERSION = '1.13.3'
$NEW_JULIA_SERIES = ($NEW_JULIA_VERSION.Split('.')[0..1] -join '.')
try {
    # Read the shared batch configuration without modifying it.
    $ConfigBat = Join-Path $PSScriptRoot 'winpython_install_para1.bat'
    if (-not (Test-Path -LiteralPath $ConfigBat -PathType Leaf)) {
        throw "Configuration file not found: $ConfigBat"
    }
    # Execute in a child CMD process; preserve any inherited JULIA_BASE_PATH.
    $Command = 'call "' + $ConfigBat + '" >nul && set JULIA_BASE_PATH'
    $ConfigOutput = & $env:ComSpec /d /c $Command
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read JULIA_BASE_PATH from batch configuration.' }
    $BaseEntry = $ConfigOutput | Where-Object { $_ -match '^JULIA_BASE_PATH=' } | Select-Object -First 1
    if (-not $BaseEntry) { throw 'JULIA_BASE_PATH is not defined.' }
    $JULIA_BASE_PATH = $BaseEntry.Substring('JULIA_BASE_PATH='.Length)
    if (-not (Test-Path -LiteralPath $JULIA_BASE_PATH -PathType Container)) {
        throw "Invalid JULIA_BASE_PATH: $JULIA_BASE_PATH"
    }
    $JULIA_DEPOT_PATH = Join-Path $JULIA_BASE_PATH '.Julia'
    Write-Host "[CONFIG] $ConfigBat"
    Write-Host "[JULIA_BASE_PATH] $JULIA_BASE_PATH"
    $JuliaExe = @("Julia-$NEW_JULIA_VERSION", "julia-$NEW_JULIA_VERSION-win64") | ForEach-Object { Join-Path $JULIA_BASE_PATH "$_\bin\julia.exe" } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $JuliaExe) { throw 'Julia executable not found. Check JULIA_BASE_PATH and NEW_JULIA_VERSION.' }
    $env:JULIA_DEPOT_PATH = $JULIA_DEPOT_PATH
    $Old = Join-Path $JULIA_DEPOT_PATH "environments\v$OLD_JULIA_SERIES"
    $New = Join-Path $JULIA_DEPOT_PATH "environments\v$NEW_JULIA_SERIES"
    $Source = Join-Path $Old 'Project.toml'
    if ($Old -eq $New) { throw 'Source and destination must differ.' }
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) { throw "Missing source: $Source" }
    & $JuliaExe --startup-file=no --version
    if ($LASTEXITCODE -ne 0) { throw 'Julia version check failed.' }
    Write-Host "Source: $Old`nDestination: $New`nDepot: $JULIA_DEPOT_PATH"
    if ((Read-Host 'Migrate packages? [y/N]') -ne 'y') { exit 0 }
    if (Test-Path -LiteralPath $New) {
        $Backup = "$New.backup-$(Get-Date -Format yyyyMMdd-HHmmss-fff)"
        Move-Item -LiteralPath $New -Destination $Backup
        Write-Host "[BACKUP] $Backup"
    }
    New-Item -ItemType Directory -Path $New -Force | Out-Null
    Copy-Item -LiteralPath $Source -Destination (Join-Path $New 'Project.toml')
    $env:JULIA_PKG_PRECOMPILE_AUTO = '0'
    function Invoke-JuliaStep([string]$Name, [string]$Code) {
        Write-Host "`n[STEP] $Name" -ForegroundColor Cyan
        & $JuliaExe --startup-file=no "--project=$New" -e $Code
        if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit $LASTEXITCODE). Existing depot and backups retained." }
    }
    Invoke-JuliaStep 'Registry update' 'using Pkg; Pkg.Registry.update()'
    Invoke-JuliaStep 'Resolve dependencies' 'using Pkg; Pkg.resolve()'
    Invoke-JuliaStep 'Instantiate packages' 'using Pkg; Pkg.instantiate()'
    Invoke-JuliaStep 'Update packages' 'using Pkg; Pkg.update()'
    Invoke-JuliaStep 'Rebuild IJulia if present' 'using Pkg; n = String(UInt8[73,74,117,108,105,97]); if haskey(Pkg.project().dependencies, n); Pkg.build(n); end'
    Invoke-JuliaStep 'Precompile packages' 'using Pkg; Pkg.precompile()'
    Invoke-JuliaStep 'Package status' 'using Pkg; Pkg.status(); println(DEPOT_PATH); println(Base.active_project())'
    Write-Host "`n[SUCCESS] Migration completed." -ForegroundColor Green
    $Cache = Join-Path $JULIA_DEPOT_PATH "compiled\v$OLD_JULIA_SERIES"
    if ((Test-Path -LiteralPath $Cache) -and ((Read-Host "Delete old compilation cache $Cache ? [y/N]") -eq 'y')) {
        Remove-Item -LiteralPath $Cache -Recurse -Force
    }
    if ((Read-Host 'Run Julia package garbage collection? [y/N]') -eq 'y') {
        Invoke-JuliaStep 'Garbage collection' 'using Pkg; Pkg.gc()'
    }
    Write-Host 'Old Project.toml and Manifest.toml retained. Register the new Julia kernel in your WinPython kernel manager.'
    exit 0
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
