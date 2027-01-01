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
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$OutputEncoding = [Console]::OutputEncoding
try {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    # Append if the same step is started twice within the same minute.
    function Write-Log([string]$Message) {
        Write-Host $Message
        $Message | Out-File -LiteralPath $log -Append -Encoding utf8
    }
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
    & $exe --version 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
    $versionRC = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($versionRC -ne 0) { throw "Julia version check failed: $versionRC" }
    $ErrorActionPreference = 'Continue'
    if ([IO.Path]::GetFileName($scriptPath) -in @('julia_pkg_dependency_preflight.jl','julia_pkg_transactional_install.jl')) {
        $integrity = Join-Path (Split-Path -Parent $scriptPath) 'julia_depot_integrity_check.jl'
        Write-Log '[INTEGRITY] Checking cached TOML files before dependency resolution.'
        & $exe @threadArgs --startup-file=no --history-file=no --project=@stdlib --color=no $integrity 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
        $integrityRC = $LASTEXITCODE
        if ($integrityRC -ne 0) { throw "Depot integrity scan failed ($integrityRC). Run julia_depot_repair-ps1.bat; review non-null-byte syntax errors manually." }
    }
    if ([IO.Path]::GetFileName($scriptPath) -in @('julia_pkg_dependency_preflight.jl','julia_pkg_transactional_install.jl')) {
        $artifactScan = Join-Path (Split-Path -Parent $scriptPath) 'julia_artifact_integrity_check.jl'
        Write-Log '[INTEGRITY] Checking artifact tree hashes.'
        & $exe @threadArgs --startup-file=no --history-file=no --project=@stdlib --color=no $artifactScan 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
        if ($LASTEXITCODE -ne 0) { throw 'Artifact scan failed. Run julia_depot_repair-ps1.bat -Artifacts; review before repair.' }
    }
    Write-Log "[EXECUTE] Starting Julia script: $scriptPath"
    $startupProject = '@v#.#'
    if ([IO.Path]::GetFileName($scriptPath) -eq 'julia_pkg_check.jl') {
        $startupProject = '@stdlib'
        $env:JULIA_LOAD_PATH = '@stdlib'
    }
    & $exe @threadArgs --startup-file=no --history-file=no --project=$startupProject --color=no $scriptPath @args 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
    $rc = $LASTEXITCODE
    Write-ResourceSnapshot
    $ErrorActionPreference = 'Stop'
} catch {
    $rc = 1
    $message = '[ERROR] ' + $_.ToString()
    Write-Host $message
    try { $message | Out-File -LiteralPath $log -Append -Encoding utf8 } catch { Write-Host $_ }
} finally {
    $message = "[INFO] Julia exit code: $rc`n========== END $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =========="
    try { Write-Log $message } catch { Write-Host $message; Write-Host $_; $rc = 1 }
    Write-Host "[LOG] $log"
}
exit $rc
