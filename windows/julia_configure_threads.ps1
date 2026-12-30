param([int]$Threads=0,[int]$GCThreads=0,[int]$InteractiveThreads=1)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'julia_threads_common.ps1')
Assert-ThreadAdmin
$j = Select-ThreadJulia
$wp = Select-ThreadItem @(Get-WinPythonInstallations | Where-Object Type -eq 'NORMAL') 'Python'
$cpu = @(Get-CimInstance Win32_Processor)
$logical = [int](($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum)
$physical = [int](($cpu | Measure-Object NumberOfCores -Sum).Sum)
Write-Host "Physical=$physical Logical=$logical"
if ($Threads -eq 0) { $Threads = [int](Read-Host "Computational threads (1-$logical)") }
if ($GCThreads -eq 0) { $GCThreads = [int](Read-Host "GC mark threads (1-$Threads)") }
if ($Threads -lt 1 -or $Threads -gt $logical -or $GCThreads -lt 1 -or $GCThreads -gt $Threads -or $InteractiveThreads -lt 0 -or $InteractiveThreads -gt $logical) { throw 'Invalid thread counts.' }
$logdir=Join-Path $env:USERPROFILE 'Downloads'; New-Item -ItemType Directory -Force -Path $logdir | Out-Null
$log=Join-Path $logdir ('Julia-Thread-Configure-'+(Get-Date -Format 'yyyyMMdd-HHmmssfff')+'.txt')
$helper=Join-Path $PSScriptRoot 'julia_configure_threads.py'
$verify=Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_verify_threads.jl'
# Python handles JSON and rollback; inherit console for confirmation.
& $wp.Python $helper $j.Exe $j.Depot $wp.PythonDir $Threads $InteractiveThreads $GCThreads $verify $log
exit $LASTEXITCODE
