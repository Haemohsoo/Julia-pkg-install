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
    # Discover WinPython for diagnostics only; do not change either Python bridge.
    if ([IO.Path]::GetFileName($scriptPath) -in @('julia_pkg_transactional_install.jl','julia_pkg_pyplot_repair.jl')) {
        $env:JULIA_INSTALL_WINPYTHON_EXE = ''
        if ($WINPYTHON_INSTALL_PATH -and (Test-Path -LiteralPath $WINPYTHON_INSTALL_PATH)) {
            $wp = @(Get-ChildItem -LiteralPath $WINPYTHON_INSTALL_PATH -Directory | ForEach-Object {
                if ($_.Name -match '^WPy64-(\d+)$') {
                    $v = [long]$Matches[1]
                    $p = Join-Path $_.FullName 'python\python.exe'
                    if (Test-Path -LiteralPath $p -PathType Leaf) {
                        [pscustomobject]@{ Version = $v; Exe = $p }
                    }
                }
            } | Sort-Object Version -Descending)
            if ($wp.Count -gt 0) { $env:JULIA_INSTALL_WINPYTHON_EXE = $wp[0].Exe }
        }
        Write-Log "[WINPYTHON CANDIDATE] $env:JULIA_INSTALL_WINPYTHON_EXE"
    }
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
    Write-Log "[EXECUTE] Starting Julia script: $scriptPath"
    $startupProject = '@v#.#'
    if ([IO.Path]::GetFileName($scriptPath) -eq 'julia_pkg_check.jl') {
        $startupProject = '@stdlib'
        $env:JULIA_LOAD_PATH = '@stdlib'
    }
    & $exe --startup-file=no --history-file=no --project=$startupProject --color=no $scriptPath @args 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
    $rc = $LASTEXITCODE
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
