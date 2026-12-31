$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'julia_threads_common.ps1')
Assert-ThreadAdmin
$j=Select-ThreadJulia
. (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
. (Join-Path $PSScriptRoot 'julia_external_python.ps1')
Initialize-JuliaExternalPython -Root $WINPYTHON_INSTALL_PATH -Depot $j.Depot -Reselect
$env:JULIA_DEPOT_PATH=$j.Depot
$env:JULIA_LOAD_PATH='@;@stdlib'
$env:JULIA_PKG_PRECOMPILE_AUTO='0'
$env:MPLBACKEND='Agg'
$env:JULIA_NUM_PRECOMPILE_TASKS='1'
$probe=Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_verify_external_python.jl'
& $j.Exe --startup-file=no '--project=@v#.#' --threads=1 $probe
if ($LASTEXITCODE -ne 0) { throw 'Julia bridge verification failed; no persistent changes made.' }
$roots=@(Get-WinPythonInstallations -Root $WINPYTHON_INSTALL_PATH | Where-Object Type -eq 'NORMAL' | ForEach-Object {$_.PythonDir})
& $env:JULIA_PYTHONCALL_EXE (Join-Path $PSScriptRoot 'julia_persist_external_python.py') $j.Exe $j.Depot @roots
exit $LASTEXITCODE
