$ErrorActionPreference = 'Stop'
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
    $exe = $env:JULIA_EXE
    if (-not $exe) { $exe = 'julia.exe' }
    . (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
    if (-not $JULIA_BASE_PATH) { throw 'JULIA_BASE_PATH is not defined.' }
    $env:JULIA_DEPOT_PATH = Join-Path $JULIA_BASE_PATH '.Julia'
    $env:JULIA_INSTALL_DEPOT = $env:JULIA_DEPOT_PATH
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
    & $exe --startup-file=no --project=@v#.# --color=no $scriptPath @args 2>&1 | ForEach-Object { Write-Log ($_.ToString()) }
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
