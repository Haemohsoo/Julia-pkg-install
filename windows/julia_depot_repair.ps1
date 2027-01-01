param([switch]$RestoreArtifacts, [switch]$VerifyPackageSources, [switch]$RepairPackageTrees, [switch]$RestorePackageTrees, [switch]$Repair, [switch]$Artifacts, [switch]$PackageTrees, [switch]$ComparePackageTrees, [string]$ComparisonRoot = 'F:\Julia-package-comparison', [string]$QuarantineRoot = 'F:\Julia-depot-quarantine')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
$root = Join-Path $JULIA_INSTALL_PATH '.Julia\packages'
if (!(Test-Path -LiteralPath $root -PathType Container)) { throw "Missing package cache: $root" }
$root = (Get-Item -LiteralPath $root).FullName
$bad = @{}

if ($RestoreArtifacts -or $VerifyPackageSources) {
    if (($RestoreArtifacts -and $VerifyPackageSources) -or $RepairPackageTrees -or $RestorePackageTrees -or $Repair -or $Artifacts -or $PackageTrees -or $ComparePackageTrees) { throw 'Use one recovery mode alone.' }
    if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Close all Julia processes first.' }
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH '.Julia'
    $exe = $env:JULIA_EXE
    if (!$exe) {
        $exe = Get-ChildItem -LiteralPath $JULIA_INSTALL_PATH -Directory | Where-Object { $_.Name -match '^Julia-\d+\.\d+\.\d+$' } | Sort-Object { [version]($_.Name.Substring(6)) } -Descending | ForEach-Object { Join-Path $_.FullName 'bin\julia.exe' } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
    if (!$exe) { throw 'Julia executable not found' }
    $common = Join-Path (Split-Path -Parent $PSScriptRoot) 'common'
    if ($RestoreArtifacts) {
        if ((Read-Host 'Type RESTORE to download the two missing artifacts') -cne 'RESTORE') { exit 1 }
        if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Julia is running.' }
        & $exe --startup-file=no --project=@stdlib --threads=2,0 --gcthreads=1,0 (Join-Path $common 'julia_artifact_restore.jl')
    } else {
        $report = Join-Path $ComparisonRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
        & $exe --startup-file=no --project=@stdlib --threads=2,0 --gcthreads=1,0 (Join-Path $common 'julia_package_source_compare.jl') $report --strict
    }
    exit $LASTEXITCODE
}

if ($RepairPackageTrees -or $RestorePackageTrees) {
    if (($RepairPackageTrees -and $RestorePackageTrees) -or $Repair -or $Artifacts -or $PackageTrees -or $ComparePackageTrees) { throw 'Use one recovery mode alone.' }
    if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Close all Julia processes before recovery.' }
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH '.Julia'
    $exe = $env:JULIA_EXE
    if (!$exe) {
        $exe = Get-ChildItem -LiteralPath $JULIA_INSTALL_PATH -Directory | Where-Object { $_.Name -match '^Julia-\d+\.\d+\.\d+$' } | Sort-Object { [version]($_.Name.Substring(6)) } -Descending | ForEach-Object { Join-Path $_.FullName 'bin\julia.exe' } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
    if (!$exe) { throw 'Julia executable not found' }
    $mode = if ($RepairPackageTrees) { 'repair' } else { 'restore' }
    $dest = Join-Path $QuarantineRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    Write-Host "[RECOVERY] $mode; backup: $dest"
    if ((Read-Host 'Type RECOVER to proceed with the five explicitly selected package versions') -cne 'RECOVER') { exit 1 }
    if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Julia is running.' }
    $scanner = Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_package_source_recover.jl'
    & $exe --startup-file=no --project=@stdlib --threads=2,0 --gcthreads=1,0 $scanner $mode $dest
    exit $LASTEXITCODE
}

if ($ComparePackageTrees -and ($PackageTrees -or $Artifacts -or $Repair)) { throw "ComparePackageTrees is read-only; use alone." }
if ($PackageTrees) {
    if ($Artifacts -or $Repair) { throw "PackageTrees is read-only; do not combine with Artifacts or Repair." }
}
if ($Artifacts -or $PackageTrees -or $ComparePackageTrees) {
    $root = Join-Path $JULIA_INSTALL_PATH ".Julia\artifacts"
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH ".Julia"
    $exe = $env:JULIA_EXE
    if (!$exe) {
        $exe = Get-ChildItem -LiteralPath $JULIA_INSTALL_PATH -Directory | Where-Object { $_.Name -match '^Julia-\d+\.\d+\.\d+$' } | Sort-Object { [version]($_.Name.Substring(6)) } -Descending | ForEach-Object { Join-Path $_.FullName "bin\julia.exe" } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
    if (!$exe) { throw "Julia executable not found" }
    $scanner = Join-Path (Split-Path -Parent $PSScriptRoot) "common\julia_artifact_integrity_check.jl"
    if ($PackageTrees) { $scanner = Join-Path (Split-Path -Parent $PSScriptRoot) "common\julia_package_integrity_check.jl" }
    if ($ComparePackageTrees) {
        if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Close all Julia processes before comparison.' }
        $scanner = Join-Path (Split-Path -Parent $PSScriptRoot) "common\julia_package_source_compare.jl"
        $report = Join-Path $ComparisonRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
        Write-Host "[COMPARISON REPORT] $report"
        & $exe --startup-file=no --project=@stdlib --threads=2,0 --gcthreads=1,0 $scanner $report
        exit $LASTEXITCODE
    }
    $ErrorActionPreference = "Continue"
    & $exe --startup-file=no --project=@stdlib --threads=2,0 --gcthreads=1,0 $scanner | ForEach-Object {
        Write-Host $_
        if ($_ -match '^\[CORRUPTED\] ([0-9a-f]{40})$') { $bad[$Matches[1]] = $true }
    }
    $scanRC = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    if ($PackageTrees) { exit $scanRC }
    if ($scanRC -notin @(0,2) -or ($scanRC -eq 2 -and !$bad.Count)) { throw "Artifact scan failed: $scanRC" }
} else {
$count = 0
foreach ($file in Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.toml') {
    $count++
    $bytes = [IO.File]::ReadAllBytes($file.FullName)
    if ([Array]::IndexOf($bytes, [byte]0) -ge 0) {
        $parts = $file.FullName.Substring($root.Length + 1).Split('\')
        if ($parts.Count -lt 3) { throw "Unexpected cache layout: $($file.FullName)" }
        $rel = Join-Path $parts[0] $parts[1]
        $bad[$rel] = $true
        Write-Host "[NULL_BYTES] $($file.FullName)"
    }
}
Write-Host "[SCAN] TOML files=$count affected versions=$($bad.Count)"
$bad.Keys | Sort-Object | ForEach-Object { Write-Host "[PACKAGE VERSION] $_" }
}
if (!$bad.Count) { exit 0 }
if (!$Repair) { if ($Artifacts) { exit 2 }; exit 0 }
if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Close all Julia processes before repair.' }
$dest = Join-Path $QuarantineRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
Write-Host "[QUARANTINE] $dest"
if ((Read-Host 'Type QUARANTINE to copy, verify and remove affected cache directories') -cne 'QUARANTINE') { exit 1 }
if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Julia is running.' }
New-Item -ItemType Directory -Path $dest | Out-Null
$manifest = Join-Path $dest 'recovery.csv'
function Get-TreeHashes([string]$Path) {
    @(Get-ChildItem -LiteralPath $Path -Recurse -Force -File | ForEach-Object {
        $_.FullName.Substring($Path.Length + 1) + '|' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
    } | Sort-Object)
}
foreach ($rel in ($bad.Keys | Sort-Object)) {
    $src = Join-Path $root $rel
    $target = Join-Path $dest $rel
    if ($Artifacts) { $target = Join-Path (Join-Path $dest 'artifacts') $rel }
    if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Julia started during repair.' }
    $items = @(Get-Item -LiteralPath $src) + @(Get-ChildItem -LiteralPath $src -Recurse -Force)
    if (@($items | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count) { throw "Reparse point in $src; manual review required." }
    New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
    Copy-Item -LiteralPath $src -Destination $target -Recurse -Force
    $a = @(Get-TreeHashes $src); $b = @(Get-TreeHashes $target)
    if (!$a.Count -or $a.Count -ne $b.Count -or (Compare-Object $a $b)) { throw "Backup verification failed: $src" }
    [pscustomobject]@{Original=$src; Backup=$target; Status='VerifiedBackup'} | Export-Csv -LiteralPath $manifest -Append -NoTypeInformation -Encoding UTF8
    if (Get-Process -Name julia -ErrorAction SilentlyContinue) { throw 'Julia started during repair.' }
    Remove-Item -LiteralPath $src -Recurse -Force
    [pscustomobject]@{Original=$src; Backup=$target; Status='Quarantined'} | Export-Csv -LiteralPath $manifest -Append -NoTypeInformation -Encoding UTF8
    Write-Host "[QUARANTINED] $rel"
}
Write-Host "[PASS] Quarantine completed. Manifest: $manifest"
Write-Host 'Run dependency preflight to download clean copies.'
