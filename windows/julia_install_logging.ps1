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

$scriptPath = $env:JULIA_INSTALL_SCRIPT
$logDir = Join-Path $env:USERPROFILE 'Downloads'
$timestamp = Get-Date -Format 'yyMMddHHmmssfff'
$log = Join-Path $logDir (([IO.Path]::GetFileNameWithoutExtension($scriptPath)) + '-log_' + $timestamp + '.txt')
$rc = 1
$runDir = Join-Path $logDir ("Julia-install-" + $timestamp + "-" + $PID)
$summary = Join-Path $runDir 'timing-summary.csv'
$stack = New-Object System.Collections.ArrayList
$sequence = 0
$overall = [Diagnostics.Stopwatch]::StartNew()
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$OutputEncoding = [Console]::OutputEncoding
try {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    New-Item -ItemType Directory -Path $runDir -Force | Out-Null
    function Save-Timing($step, $status, $seconds) {
        [pscustomobject]@{ ID=$step.ID; Parent=$step.Parent; Step=$step.Name; Start=$step.Start; End=(Get-Date -Format o); Status=$status; Seconds=[math]::Round($seconds,3); Log=$step.File } |
            Export-Csv -LiteralPath $summary -Append -NoTypeInformation -Encoding UTF8
    }
    function Start-Step([string]$name) {
        $script:sequence++
        $safe = $name -replace '[^A-Za-z0-9_.-]', '_'
        if ($safe.Length -gt 100) { $safe = $safe.Substring(0,100) }
        $parent = if ($stack.Count) { $stack[$stack.Count-1].ID } else { 0 }
        $step = [pscustomobject]@{ ID=$script:sequence; Parent=$parent; Name=$name; Start=(Get-Date -Format o); Clock=[Diagnostics.Stopwatch]::StartNew(); File=Join-Path $runDir ('{0:D4}-{1}.txt' -f $script:sequence,$safe) }
        [void]$stack.Add($step)
        "[START] $($step.Start) $name" | Out-File -LiteralPath $step.File -Encoding utf8
        Save-Timing $step 'STARTED' 0
    }
    function Stop-Step([string]$status, [double]$seconds = -1) {
        if (!$stack.Count) { return }
        $step = $stack[$stack.Count-1]
        $step.Clock.Stop()
        if ($seconds -lt 0) { $seconds = $step.Clock.Elapsed.TotalSeconds }
        $line = "[END] $status $($step.Name) elapsed=$([math]::Round($seconds,3)) seconds"
        Write-Host $line
        $line | Out-File -LiteralPath $step.File -Append -Encoding utf8
        $line | Out-File -LiteralPath $log -Append -Encoding utf8
        Save-Timing $step $status $seconds
        $stack.RemoveAt($stack.Count-1)
    }
    function Write-Log([string]$Message) {
        if ($Message -match '^\[STEP BEGIN\] (.+)$') { Start-Step $Matches[1] }
        Write-Host $Message
        $Message | Out-File -LiteralPath $log -Append -Encoding utf8
        foreach ($step in $stack) { $Message | Out-File -LiteralPath $step.File -Append -Encoding utf8 }
        if ($Message -match '^\[STEP END\] (PASS|FAIL) ([0-9.eE+-]+)$') {
            Stop-Step $Matches[1] ([double]::Parse($Matches[2],[Globalization.CultureInfo]::InvariantCulture))
        }
    }
    Start-Step 'launcher-setup'
    Write-Log "`n========== START $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =========="
    Write-Log "[RUN] $scriptPath"
    . (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
    if (-not $JULIA_INSTALL_PATH) { throw 'JULIA_INSTALL_PATH is not defined.' }
    # Respect an explicit executable; otherwise select the latest installed release.
    $exe = $env:JULIA_EXE
    if (-not $exe) {
        $candidates = @(Get-ChildItem -LiteralPath $JULIA_INSTALL_PATH -Directory | ForEach-Object {
            if ($_.Name -match '^Julia-(\d+\.\d+\.\d+)$') {
                $v = [version]$Matches[1]
                $p = Join-Path $_.FullName 'bin\julia.exe'
                if (Test-Path -LiteralPath $p -PathType Leaf) {
                    [pscustomobject]@{ Version = $v; Exe = $p }
                }
            }
        } | Sort-Object Version -Descending)
        if ($candidates.Count -eq 0) { throw 'No Julia release found under JULIA_INSTALL_PATH.' }
        $exe = $candidates[0].Exe
    }
    # RCall uses the existing R installation; do not change permanent PATH.
    if (-not $env:R_HOME -and $R_INSTALL_PATH -and (Test-Path -LiteralPath $R_INSTALL_PATH)) {
        $r = @(Get-ChildItem -LiteralPath $R_INSTALL_PATH -Directory | ForEach-Object {
            if ($_.Name -match '^R-(\d+\.\d+\.\d+)$') {
                $v = [version]$Matches[1]
                if ((Test-Path (Join-Path $_.FullName 'bin\Rscript.exe')) -or (Test-Path (Join-Path $_.FullName 'bin\x64\Rscript.exe'))) {
                    [pscustomobject]@{ Version = $v; Home = $_.FullName }
                }
            }
        } | Sort-Object Version -Descending)
        if ($r.Count -gt 0) { $env:R_HOME = $r[0].Home }
    }
    # Use existing NORMAL WinPython; never create a managed Conda environment.
    . (Join-Path $PSScriptRoot 'julia_external_python.ps1')
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH '.Julia'
    # Default to conservative process-local limits; FULL is explicit opt-out.
    $mode = $env:JULIA_INSTALL_MODE
    if (-not $mode) { $mode = 'SAFE' }
    if ($mode -notin @('SAFE','FULL')) { throw 'JULIA_INSTALL_MODE must be SAFE or FULL.' }
    $threadArgs = @()
    if ($mode -eq 'SAFE') {
        $env:JULIA_NUM_THREADS = '2,0'
        $env:JULIA_NUM_GC_THREADS = '1,0'
        $env:JULIA_NUM_PRECOMPILE_TASKS = '1'
        $env:JULIA_PKG_CONCURRENT_DOWNLOADS = '2'
        $env:OPENBLAS_NUM_THREADS = '1'
        $env:OMP_NUM_THREADS = '1'
        $env:MKL_NUM_THREADS = '1'
        $env:JULIA_INSTALL_GROUP_SIZE = '5'
        $threadArgs = @('--threads=2,0','--gcthreads=1,0')
    }
    foreach ($key in @('JULIA_PRECOMPILE_MODE','JULIA_VERIFY_MODE')) {
        $value = [Environment]::GetEnvironmentVariable($key, 'Process')
        if (-not $value) { $value = 'ESSENTIAL' }
        $value = $value.Trim().ToUpperInvariant()
        if ($value -notin @('NONE','ESSENTIAL','FULL')) { throw "Invalid ${key}: $value" }
        [Environment]::SetEnvironmentVariable($key, $value, 'Process')
        Write-Log "[POLICY] $key=$value"
    }
    Write-Log "[INSTALL MODE] $mode"
    Write-Log "[LIMITS] Julia=$env:JULIA_NUM_THREADS GC=$env:JULIA_NUM_GC_THREADS Precompile=$env:JULIA_NUM_PRECOMPILE_TASKS Downloads=$env:JULIA_PKG_CONCURRENT_DOWNLOADS BLAS=$env:OPENBLAS_NUM_THREADS"
    function Write-ResourceSnapshot {
        try {
            $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
            Write-Log ("[MEMORY] Free={0:N2} GiB Total={1:N2} GiB" -f ($os.FreePhysicalMemory / 1MB), ($os.TotalVisibleMemorySize / 1MB))
            foreach ($path in @($env:JULIA_DEPOT_PATH,$env:TEMP,$logDir)) {
                $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($path))
                Write-Log ("[DISK] {0} Free={1:N2} GiB" -f $drive.Name, ($drive.AvailableFreeSpace / 1GB))
                if ($drive.AvailableFreeSpace -lt 5GB) { Write-Log '[WARNING] Less than 5 GiB free; installation may fail.' }
            }
        } catch { Write-Log "[RESOURCE WARNING] $_" }
    }
    Write-ResourceSnapshot
    Stop-Step PASS
    # Do not start a package-writing transaction on an almost-full drive.
    $leaf = [IO.Path]::GetFileName($scriptPath)
    if (($leaf -in @('Julia pkg install_all.jl','julia_pkg_transactional_install.jl')) -and ('--verify-only' -notin $args)) {
        foreach ($path in @($env:JULIA_DEPOT_PATH,$env:TEMP)) {
            $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($path))
            if ($drive.AvailableFreeSpace -lt 5GB) { throw "Insufficient free space on $($drive.Name): minimum 5 GiB before installation." }
        }
    }
    Start-Step external-python-setup
    Initialize-JuliaExternalPython -Root $WINPYTHON_INSTALL_PATH -Depot $env:JULIA_DEPOT_PATH
    Write-Log "[PYTHONCALL EXE] $env:JULIA_PYTHONCALL_EXE"
    Write-Log "[CONDAPKG BACKEND] $env:JULIA_CONDAPKG_BACKEND"
    # Keep the existing Windows-specific Kaleido fallback policy.
    $env:JULIA_INSTALL_KALEIDO_FALLBACK = '1'
    Write-Log "[R_HOME] $env:R_HOME"
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_INSTALL_PATH '.Julia'
    $env:IJULIA_NODEFAULTKERNEL = '1'
    $env:JULIA_PROJECT = '@v#.#'
    $env:JULIA_LOAD_PATH = '@;@v#.#;@stdlib'
    $env:JULIA_PKG_PRECOMPILE_AUTO = '0'
    Write-Log "[JULIA_DEPOT_PATH] $env:JULIA_DEPOT_PATH"
    Write-Log "[JULIA_EXE] $exe"
    Write-Log "[RECOVERY] $env:JULIA_INSTALL_RECOVERY"
    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) { throw "Julia script not found: $scriptPath" }
    Set-Location -LiteralPath (Split-Path -Parent $scriptPath)
    # Native stderr must not terminate the pipeline in Windows PowerShell.
    $ErrorActionPreference = 'Continue'
    Stop-Step PASS
    Start-Step julia-version
    & $exe --version 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
    $versionRC = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Stop-Step $(if ($versionRC -eq 0) { 'PASS' } else { 'FAIL' })
    if ($versionRC -ne 0) { throw "Julia version check failed: $versionRC" }
    $ErrorActionPreference = 'Continue'
    if ([IO.Path]::GetFileName($scriptPath) -in @('julia_pkg_dependency_preflight.jl','julia_pkg_transactional_install.jl','Julia pkg install_all.jl')) {
        $integrity = Join-Path (Split-Path -Parent $scriptPath) 'julia_depot_integrity_check.jl'
        Write-Log '[INTEGRITY] Checking cached TOML files before dependency resolution.'
        Start-Step initial-depot-scan
        & $exe @threadArgs --startup-file=no --history-file=no --project=@stdlib --color=no $integrity 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
        $integrityRC = $LASTEXITCODE
        Stop-Step $(if ($integrityRC -eq 0) { 'PASS' } else { 'FAIL' })
        if ($integrityRC -ne 0) { throw "Depot integrity scan failed ($integrityRC). Run julia_depot_repair-ps1.bat; review non-null-byte syntax errors manually." }
    }
    if ([IO.Path]::GetFileName($scriptPath) -in @('julia_pkg_dependency_preflight.jl','julia_pkg_transactional_install.jl','Julia pkg install_all.jl')) {
        $artifactScan = Join-Path (Split-Path -Parent $scriptPath) 'julia_artifact_integrity_check.jl'
        Write-Log '[INTEGRITY] Checking artifact tree hashes.'
        Start-Step initial-artifact-scan
        & $exe @threadArgs --startup-file=no --history-file=no --project=@stdlib --color=no $artifactScan 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
        $artifactRC = $LASTEXITCODE
        Stop-Step $(if ($artifactRC -eq 0) { 'PASS' } else { 'FAIL' })
        if ($artifactRC -ne 0) { throw 'Artifact scan failed. Run julia_depot_repair-ps1.bat -Artifacts; review before repair.' }
    }
    Write-Log "[EXECUTE] Starting Julia script: $scriptPath"
    $startupProject = '@v#.#'
    if ([IO.Path]::GetFileName($scriptPath) -eq 'julia_pkg_check.jl') {
        $startupProject = '@stdlib'
        $env:JULIA_LOAD_PATH = '@stdlib'
    }
    Start-Step ([IO.Path]::GetFileNameWithoutExtension($scriptPath))
    & $exe @threadArgs --startup-file=no --history-file=no --project=$startupProject --color=no $scriptPath @args 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
    $rc = $LASTEXITCODE
    while ($stack.Count -gt 1) { Stop-Step INCOMPLETE }
    Stop-Step $(if ($rc -eq 0) { 'PASS' } else { 'FAIL' })
    Write-ResourceSnapshot
    $ErrorActionPreference = 'Stop'
} catch {
    $rc = 1
    $message = '[ERROR] ' + $_.ToString()
    Write-Host $message
    try { Write-Log $message } catch { Write-Host $_ }
} finally {
    try {
        while ($stack.Count) { Stop-Step INCOMPLETE }
        $overall.Stop()
        $total = [pscustomobject]@{ ID=0; Parent=0; Name='TOTAL'; Start=(Get-Date).AddSeconds(-$overall.Elapsed.TotalSeconds).ToString('o'); File=$log }
        Save-Timing $total $(if ($rc -eq 0) { 'PASS' } else { 'FAIL' }) $overall.Elapsed.TotalSeconds
        Import-Csv -LiteralPath $summary | Where-Object { $_.Status -ne 'STARTED' } | Sort-Object { [double]$_.Seconds } -Descending | Format-Table ID,Parent,Step,Status,Seconds -AutoSize | Out-String -Width 240 | Out-File (Join-Path $runDir 'timing-ranked.txt') -Encoding utf8
        Write-Host "[STEP LOGS] $runDir"
    } catch { Write-Host "[TIMING ERROR] $_"; $rc = 1 }
    $message = "[INFO] Julia exit code: $rc`n========== END $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =========="
    try { Write-Log $message } catch { Write-Host $message; Write-Host $_; $rc = 1 }
    Write-Host "[LOG] $log"
}
exit $rc
