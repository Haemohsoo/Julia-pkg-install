$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'winpython_install_para1.ps1')
$compiler = Join-Path $MSYS2_INSTALL_PATH 'ucrt64\bin'
$tools = Join-Path $VCPKG_INSTALL_PATH 'downloads\tools'
function Find-Tool($name) {
    $candidates = @(Get-ChildItem -LiteralPath $tools -Directory | Where-Object Name -Match "^$name-\d" | Sort-Object @{Expression={if ($_.Name -match '(\d+\.\d+\.\d+)') {[version]$Matches[1]} else {[version]'0.0.0'}}} -Descending)
    foreach ($dir in $candidates) {
        $file = Get-ChildItem -LiteralPath $dir.FullName -Filter "$name.exe" -Recurse -File | Select-Object -First 1
        if ($file) { return $file.FullName }
    }
    throw "Existing vcpkg $name not found; no automatic installation."
}
$cmake = Find-Tool 'cmake'
$ninja = Find-Tool 'ninja'
$gcc = Join-Path $compiler 'gcc.exe'
$gxx = Join-Path $compiler 'g++.exe'
foreach ($file in @($gcc,$gxx,$cmake,$ninja)) { if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing $file" }; Write-Host "[FOUND] $file" }
$names = @('PATH','CC','CXX','CMAKE_GENERATOR','CMAKE_GENERATOR_PLATFORM','CMAKE_GENERATOR_TOOLSET','CMAKE_GENERATOR_INSTANCE','JULIA_NATIVE_CMAKE','JULIA_INSTALL_SCRIPT','JULIA_NATIVE_TEST_DIR')
$saved = @{}
foreach ($name in $names) { $saved[$name] = [Environment]::GetEnvironmentVariable($name,'Process') }
$testDir = Join-Path ([System.IO.Path]::GetTempPath()) ('Julia-Native-Verify-' + [guid]::NewGuid().ToString('N'))
$rc = 1
$created = $false
try {
    New-Item -ItemType Directory -Path $testDir | Out-Null
    $created = $true
    $env:JULIA_NATIVE_TEST_DIR = $testDir
    Write-Host "[TEMP] $testDir"
    $env:PATH = "$compiler;$(Split-Path $ninja);$($saved['PATH'])"
    $env:CC = $gcc; $env:CXX = $gxx; $env:CMAKE_GENERATOR = 'Ninja'; $env:JULIA_NATIVE_CMAKE = $cmake
    foreach ($name in @('CMAKE_GENERATOR_PLATFORM','CMAKE_GENERATOR_TOOLSET','CMAKE_GENERATOR_INSTANCE')) { [Environment]::SetEnvironmentVariable($name,$null,'Process') }
    $env:JULIA_INSTALL_SCRIPT = Join-Path (Split-Path -Parent $PSScriptRoot) 'common\julia_pkg_native_verify.jl'
    & (Join-Path $PSScriptRoot 'julia_install_logging.ps1')
    $rc = $LASTEXITCODE
} finally {
    try {
        if ($created) {
            for ($attempt = 1; $attempt -le 5; $attempt++) {
                try {
                    if (Test-Path -LiteralPath $testDir) {
                        Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction Stop
                    }
                    Write-Host "[CLEANUP PASS] $testDir"
                    break
                } catch {
                    if ($attempt -eq 5) {
                        Write-Warning "[CLEANUP WARN] Temporary directory retained: $testDir : $_"
                    } else {
                        Start-Sleep -Milliseconds 500
                    }
                }
            }
        }
    } finally {
        foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name,$saved[$name],'Process') }
    }
}
exit $rc
