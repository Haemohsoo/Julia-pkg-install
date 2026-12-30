$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'julia_threads_common.ps1')
Assert-ThreadAdmin
$j=Select-ThreadJulia
$project=Join-Path $j.Depot ('environments\v'+$j.Version.Major+'.'+$j.Version.Minor)
if (!(Test-Path (Join-Path $project 'Project.toml'))) { throw 'Global project missing.' }
$logdir=Join-Path $env:USERPROFILE 'Downloads'; New-Item -ItemType Directory -Force -Path $logdir | Out-Null
$log=Join-Path $logdir ('Julia-Thread-Optimizer-'+(Get-Date -Format 'yyyyMMdd-HHmmssfff')+'.txt')
$script=Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_thread_optimizer.jl'
$old=$env:JULIA_DEPOT_PATH
try {
    $env:JULIA_DEPOT_PATH=$j.Depot
    $ErrorActionPreference='Continue'
    & $j.Exe --startup-file=no "--project=$project" --threads=1 $script 2>&1 | Tee-Object -FilePath $log
    $rc=$LASTEXITCODE
} finally { $env:JULIA_DEPOT_PATH=$old }
"Exit code: $rc" | Tee-Object -FilePath $log -Append
exit $rc
