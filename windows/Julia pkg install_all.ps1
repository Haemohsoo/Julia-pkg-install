$ErrorActionPreference = 'Stop'
# Unified entry point; preserve existing installation engines.
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host '[ERROR] Administrator privileges are required.' -ForegroundColor Red
    exit 1
}
# Preserve the previous standard launcher behavior for explicit arguments.
$forward = @($args)
if ($forward.Count -gt 0) {
    $choice = '1'
} else {
    do {
        Write-Host ''
        Write-Host '================================================'
        Write-Host '       JULIA PACKAGE INSTALLATION MANAGER'
        Write-Host '================================================'
        Write-Host '[1] Optimized installation (default ESSENTIAL precompile)'
        Write-Host '[2] Clean installation (SAFE mode; empty depot)'
        Write-Host '[3] Recover missing packages (default ESSENTIAL precompile)'
        Write-Host '[4] ESSENTIAL package installation (defer heavy optional groups)'
        Write-Host '[5] Install optional packages on demand'
        Write-Host '[0] Exit'
        $choice = (Read-Host 'Select installation method [0-5]').Trim()
    } until ($choice -in @('0','1','2','3','4','5'))
}
if ($choice -eq '0') { exit 0 }
$timer = [Diagnostics.Stopwatch]::StartNew()
$rc = 1
try {
    switch ($choice) {
        '1' {
            $env:JULIA_INSTALL_SCRIPT = Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) 'common') 'Julia pkg install_all.jl'
            & (Join-Path $PSScriptRoot 'julia_install_logging.ps1') @forward
        }
        '2' { & (Join-Path $PSScriptRoot 'julia_clean_install.ps1') }
        '4' {
            $env:JULIA_PACKAGE_INSTALL_MODE = 'ESSENTIAL'
            & (Join-Path $PSScriptRoot 'julia_pkg_transactional_install.ps1') --apply
        }
        '5' { & (Join-Path $PSScriptRoot 'julia_pkg_install_on_demand.ps1') }
        '3' { & (Join-Path $PSScriptRoot 'julia_pkg_transactional_install.ps1') --apply }
    }
    $rc = $LASTEXITCODE
    if ($null -eq $rc) { $rc = 1 }
} catch {
    Write-Host "[ERROR] $_" -ForegroundColor Red
    $rc = 1
} finally {
    $timer.Stop()
    Write-Host ('[MENU] Method {0}; elapsed {1}; exit code {2}' -f $choice,$timer.Elapsed,$rc)
}
exit $rc
