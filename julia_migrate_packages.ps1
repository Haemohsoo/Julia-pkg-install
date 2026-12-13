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

$ErrorActionPreference = 'Stop'
try {
    $ConfigPS1 = Join-Path $PSScriptRoot 'winpython_install_para1.ps1'
    if (-not (Test-Path -LiteralPath $ConfigPS1 -PathType Leaf)) { throw "Missing configuration: $ConfigPS1" }
    . $ConfigPS1
    if (-not $JULIA_BASE_PATH) { throw 'JULIA_BASE_PATH is not defined.' }
    if (-not (Test-Path -LiteralPath $JULIA_BASE_PATH -PathType Container)) {
        throw "Invalid JULIA_BASE_PATH: $JULIA_BASE_PATH"
    }
    $JULIA_DEPOT_PATH = Join-Path $JULIA_BASE_PATH '.Julia'
    Write-Host "[CONFIG] $ConfigPS1"
    Write-Host "[JULIA_BASE_PATH] $JULIA_BASE_PATH"
    $env:JULIA_DEPOT_PATH = $JULIA_DEPOT_PATH
    Write-Host "[JULIA_DEPOT_PATH] $JULIA_DEPOT_PATH"
    $Installed = @(Get-ChildItem -LiteralPath $JULIA_BASE_PATH -Directory | ForEach-Object {
        $Exe = Join-Path $_.FullName 'bin\julia.exe'
        if (Test-Path -LiteralPath $Exe -PathType Leaf) {
            $VersionText = & $Exe --startup-file=no --version
            if ($LASTEXITCODE -eq 0 -and "$VersionText" -match 'julia version (\d+)\.(\d+)\.(\d+)(\S*)') {
                [pscustomobject]@{ Version = "$($Matches[1]).$($Matches[2]).$($Matches[3])$($Matches[4])"; SortVersion = [version]"$($Matches[1]).$($Matches[2]).$($Matches[3])"; Series = "v$($Matches[1]).$($Matches[2])"; Exe = $Exe }
            }
        }
    } | Sort-Object SortVersion -Descending)
    if ($Installed.Count -eq 0) { throw 'No Julia installations found.' }
    $Current = Get-Command julia.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $Default = $Installed[0]
    if ($Current) {
        $Match = $Installed | Where-Object { $_.Exe -eq $Current.Source } | Select-Object -First 1
        if ($Match) { $Default = $Match }
    }
    Write-Host "[JULIA_VERSION] $($Default.Version) (default destination)"
    $EnvRoot = Join-Path $JULIA_DEPOT_PATH 'environments'
    $Sources = @()
    if (Test-Path -LiteralPath $EnvRoot -PathType Container) {
        $Sources = @(Get-ChildItem -LiteralPath $EnvRoot -Directory | Where-Object {
            $_.Name -match '^v\d+\.\d+$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'Project.toml') -PathType Leaf)
        } | Sort-Object { [version]$_.Name.Substring(1) } -Descending)
    }
    Write-Host "`nInstalled Julia versions:"
    foreach ($Item in $Installed) { Write-Host "  $($Item.Version) : $($Item.Exe)" }
    Write-Host "`nAvailable package environments:"
    foreach ($Item in $Sources) {
        $Label = if ($Item.Name -eq $Default.Series) { ' [DEFAULT]' } else { '' }
        Write-Host "  $($Item.Name)$Label"
    }
    if ($Sources.Count -eq 0) {
        Write-Host '[INFO] No source environment found.'
        Write-Host '[SUCCESS] No changes made.'
        exit 0
    }
    $Targets = @($Installed | Where-Object {
        $Series = $_.Series
        @($Sources | Where-Object { $_.Name -ne $Series }).Count -gt 0
    })
    if ($Targets.Count -eq 0) {
        Write-Host '[INFO] All installed versions use the same available package environment.'
        Write-Host '[INFO] Package migration is not required.'
        Write-Host '[SUCCESS] No changes made.'
        exit 0
    }
    function Select-ItemIndex([object[]]$Items, [string]$Prompt, [string]$Property) {
        for ($i = 0; $i -lt $Items.Count; $i++) { Write-Host "  $($i + 1). $($Items[$i].$Property)" }
        while ($true) {
            $Answer = Read-Host "$Prompt [1-$($Items.Count), 0=cancel]"
            $Number = 0
            if ([int]::TryParse($Answer, [ref]$Number)) {
                if ($Number -eq 0) { return -1 }
                if ($Number -ge 1 -and $Number -le $Items.Count) { return ($Number - 1) }
            }
            Write-Host '[WARNING] Invalid selection.'
        }
    }
    Write-Host "`nSelect destination Julia version:"
    $Index = Select-ItemIndex $Targets 'Destination' 'Version'
    if ($Index -lt 0) { Write-Host '[INFO] Cancelled.'; exit 0 }
    $Target = $Targets[$Index]
    $JuliaExe = $Target.Exe
    $Candidates = @($Sources | Where-Object { $_.Name -ne $Target.Series })
    Write-Host "`nSelect source package environment:"
    $Index = Select-ItemIndex $Candidates 'Source' 'Name'
    if ($Index -lt 0) { Write-Host '[INFO] Cancelled.'; exit 0 }
    $Old = $Candidates[$Index].FullName
    $New = Join-Path $EnvRoot $Target.Series
    $Source = Join-Path $Old 'Project.toml'
    if ($Old -eq $New) { throw 'Source and destination must differ.' }
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) { throw "Missing source: $Source" }
    Write-Host "Source: $Old`nDestination: $New`nDepot: $JULIA_DEPOT_PATH"
    if ((Read-Host 'Migrate packages? [y/N]') -ne 'y') { exit 0 }
    $Backup = $null
    if (Test-Path -LiteralPath $New) {
        $Backup = "$New.backup-$(Get-Date -Format yyyyMMdd-HHmmss-fff)"
        Move-Item -LiteralPath $New -Destination $Backup
        Write-Host "[BACKUP] $Backup"
    }
    try {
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
    } catch {
        if (Test-Path -LiteralPath $New) {
            $Failed = "$New.failed-$(Get-Date -Format yyyyMMdd-HHmmss-fff)"
            Move-Item -LiteralPath $New -Destination $Failed
            Write-Host "[FAILED ENVIRONMENT] $Failed"
        }
        if ($Backup) { Move-Item -LiteralPath $Backup -Destination $New; Write-Host "[RESTORED] $New" }
        throw
    }
    Write-Host "`n[SUCCESS] Migration completed." -ForegroundColor Green
    Write-Host 'Source environment retained. Register the new Julia kernel if needed.'
    exit 0
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
