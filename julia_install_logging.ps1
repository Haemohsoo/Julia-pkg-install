$ErrorActionPreference = 'Stop'
$scriptPath = $env:JULIA_INSTALL_SCRIPT
$logDir = Join-Path $env:USERPROFILE 'Downloads'
$timestamp = Get-Date -Format 'yyMMddHHmm'
$log = Join-Path $logDir (([IO.Path]::GetFileNameWithoutExtension($scriptPath)) + '-log_' + $timestamp + '.txt')
$rc = 1
try {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    # Append if the same step is started twice within the same minute.
    function Write-Log([string]$Message) {
        $Message | Tee-Object -FilePath $log -Append
    }
    Write-Log "`n========== START $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =========="
    Write-Log "[RUN] $scriptPath"
    $exe = $env:JULIA_EXE
    if (-not $exe) { $exe = 'julia.exe' }
    Write-Log "[JULIA_EXE] $exe"
    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) { throw "Julia script not found: $scriptPath" }
    Set-Location -LiteralPath (Split-Path -Parent $scriptPath)
    # Native stderr must not terminate the pipeline in Windows PowerShell.
    $ErrorActionPreference = 'Continue'
    & $exe --version 2>&1 | ForEach-Object { $_.ToString() } | Tee-Object -FilePath $log -Append
    $versionRC = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($versionRC -ne 0) { throw "Julia version check failed: $versionRC" }
    $ErrorActionPreference = 'Continue'
    & $exe --color=no $scriptPath @args 2>&1 | ForEach-Object { $_.ToString() } | Tee-Object -FilePath $log -Append
    $rc = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
} catch {
    $rc = 1
    $message = '[ERROR] ' + $_.ToString()
    Write-Host $message
    try { $message | Out-File -LiteralPath $log -Append -Encoding Unicode } catch { Write-Host $_ }
} finally {
    $message = "[INFO] Julia exit code: $rc`n========== END $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =========="
    try { Write-Log $message } catch { Write-Host $message; Write-Host $_; $rc = 1 }
    Write-Host "[LOG] $log"
}
exit $rc
