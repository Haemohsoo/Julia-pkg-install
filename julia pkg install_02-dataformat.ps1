$ErrorActionPreference = 'Stop'
$env:JULIA_INSTALL_SCRIPT = Join-Path $PSScriptRoot (([IO.Path]::GetFileNameWithoutExtension($PSCommandPath)) + '.jl')
& (Join-Path $PSScriptRoot 'julia_install_logging.ps1') @args
exit $LASTEXITCODE
