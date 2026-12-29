# Shared WinPython discovery utilities. Dot-source from converted scripts.
Set-StrictMode -Version Latest
# Path resolution
# Shared path resolution. PowerShell 5.1 compatible.
function Get-WinPythonPaths {
    param([string]$ConfigurationFile = (Join-Path $PSScriptRoot 'winpython_install_para1.ps1'))
    if (-not (Test-Path -LiteralPath $ConfigurationFile -PathType Leaf)) {
        throw "Missing parameter file: $ConfigurationFile"
    }
    . $ConfigurationFile
    $values = @{
        LANG_BASE_INSTALL_PATH = $LANG_BASE_INSTALL_PATH
        WINPYTHON_INSTALL_PATH = $WINPYTHON_INSTALL_PATH
        R_INSTALL_PATH = $R_INSTALL_PATH
        RUBY_INSTALL_PATH = $RUBY_INSTALL_PATH
        JULIA_INSTALL_PATH = $JULIA_INSTALL_PATH
        OCTAVE_INSTALL_PATH = $OCTAVE_INSTALL_PATH
    }
    $suffixes = @{
        WINPYTHON_INSTALL_PATH = 'winpython'
        R_INSTALL_PATH = 'R'
        RUBY_INSTALL_PATH = 'Ruby'
        JULIA_INSTALL_PATH = 'Julia'
        OCTAVE_INSTALL_PATH = 'GNU Octave'
    }
    $inheritedBase = $env:LANG_BASE_INSTALL_PATH
    if ($inheritedBase -and $inheritedBase -notmatch '%' -and [IO.Path]::IsPathRooted($inheritedBase)) {
        $values['LANG_BASE_INSTALL_PATH'] = $inheritedBase
        foreach ($key in $suffixes.Keys) {
            if ($values[$key] -eq (Join-Path $LANG_BASE_INSTALL_PATH $suffixes[$key])) {
                $values[$key] = Join-Path $inheritedBase $suffixes[$key]
            }
        }
    }
    foreach ($key in @($values.Keys)) {
        $candidate=[string]$values[$key]
        $inherited=[Environment]::GetEnvironmentVariable($key,'Process')
        # Only honor valid absolute inherited paths. Never accept literal %NAME%.
        if ($inherited -and $inherited -notmatch '%' -and [IO.Path]::IsPathRooted($inherited) -and (Test-Path -LiteralPath $inherited -PathType Container)) {
            $candidate=$inherited
        }
        if ($candidate -match '%' -or -not [IO.Path]::IsPathRooted($candidate)) {
            throw "Unresolved/relative path for ${key}: $candidate"
        }
        $values[$key]=$candidate
    }
    return $values
}
function Initialize-WinPythonParameters {
    if (-not $env:DOWNLOADS_BASE_DIR) { $env:DOWNLOADS_BASE_DIR = Join-Path $env:USERPROFILE 'Downloads' }
    $paths = Get-WinPythonPaths
    foreach ($key in $paths.Keys) { [Environment]::SetEnvironmentVariable($key, $paths[$key], 'Process') }
    if (-not $env:TMP_TXT_FILE) { $env:TMP_TXT_FILE = Join-Path $env:DOWNLOADS_BASE_DIR 'cxliewlkxlcvklxckiosd9w23lklksd.txt' }
    if (-not $env:TMP_TXT_FILE3) { $env:TMP_TXT_FILE3 = Join-Path $env:DOWNLOADS_BASE_DIR 'odmuchyjfduebcnjcjcsdlkjfsduoifsdfsdofpsod.txt' }
    if (-not $env:WINPYTHON_PIP_OUT_TXT) { $env:WINPYTHON_PIP_OUT_TXT = Join-Path $env:DOWNLOADS_BASE_DIR 'winpython_pip_out.txt' }
}
# Import shared bounded detection. Does not execute parent env.bat for VENV.
# Shared WinPython environment discovery (Windows PowerShell 5.1 compatible)
function Resolve-WinPythonRoot {
 param([string]$Requested = '')
 $paths = Get-WinPythonPaths
 $options = @($paths.WINPYTHON_INSTALL_PATH)
 if ($Requested) { $options = @($Requested) }
 foreach($option in $options) {
  if ([string]::IsNullOrWhiteSpace($option) -or $option.Contains('%') -or $option.Contains('$')) { continue }
  if (-not [IO.Path]::IsPathRooted($option)) { continue }
  if (Test-Path -LiteralPath $option -PathType Container) { return (Resolve-Path -LiteralPath $option).Path }
 }
 throw 'Cannot locate WinPython. Specify an existing absolute WinPython root (e.g. D:\winpython).'
}
function Get-WinPythonInstallations {
 param([string]$Root='')
 $rootPath=Resolve-WinPythonRoot $Root
 $found=@()
 foreach($dist in @(Get-ChildItem -LiteralPath $rootPath -Directory -ErrorAction Stop | Where-Object { $_.Name -like 'WPy*' } | Sort-Object Name)) {
  $candidates=@((Join-Path $dist.FullName 'python\python.exe'))
  $candidates+=@(Get-ChildItem -LiteralPath $dist.FullName -Directory -Filter 'python-*' -ErrorAction SilentlyContinue | ForEach-Object {Join-Path $_.FullName 'python.exe'})
  foreach($exe in $candidates) {
   if(Test-Path -LiteralPath $exe -PathType Leaf) {
    $found += [pscustomobject]@{Type='NORMAL';Directory=$dist.FullName;Path=$dist.FullName;Python=$exe;PythonDir=(Split-Path -Parent $exe);Name=$dist.Name;EnvBat=(Join-Path $dist.FullName 'scripts\env.bat')}
   }
  }
  $possible=@($dist.FullName) + @(Get-ChildItem -LiteralPath $dist.FullName -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
  foreach($dir in $possible) {
   $cfg=Join-Path $dir 'pyvenv.cfg';$exe=Join-Path $dir 'Scripts\python.exe'
   if((Test-Path -LiteralPath $cfg -PathType Leaf) -and (Test-Path -LiteralPath $exe -PathType Leaf)) {
    $found += [pscustomobject]@{Type='VENV';Directory=$dir;Path=$dir;Python=$exe;PythonDir=(Split-Path -Parent $exe);Name=(Split-Path $dir -Leaf);EnvBat=$null}
   }
  }
 }
 return @($found | Sort-Object Python -Unique)
}
function Get-WinPythonParent {
 param([string]$VenvDirectory)
 $cfg=Join-Path $VenvDirectory 'pyvenv.cfg'
 if(-not (Test-Path -LiteralPath $cfg -PathType Leaf)){return $null}
 $baseHomeLines=@(Get-Content -LiteralPath $cfg | Where-Object {$_ -match '^\s*home\s*='} | Select-Object -First 1)
 if($baseHomeLines.Count -eq 0){return $null}
 $path=($baseHomeLines[0] -replace '^\s*home\s*=\s*','').Trim()
 $exe=Join-Path $path 'python.exe'
 if(Test-Path -LiteralPath $exe -PathType Leaf){return $exe}
 return $null
}
function Get-WinPythonEnvironments {
 param([string]$Base=$env:WINPYTHON_INSTALL_PATH)
 if (-not $Base) { Initialize-WinPythonParameters; $Base=$env:WINPYTHON_INSTALL_PATH }
 return @(Get-WinPythonInstallations -Root $Base)
}
function Select-WinPythonEnvironment {
    param([ValidateSet('NORMAL','VENV','ALL')][string]$Type='ALL',[string]$Base=$env:WINPYTHON_INSTALL_PATH)
    $items = @(Get-WinPythonEnvironments -Base $Base | Where-Object { $Type -eq 'ALL' -or $_.Type -eq $Type })
    if ($items.Count -eq 0) { throw "No valid $Type WinPython environments found in $Base" }
    Write-Host "`nAvailable WinPython environments ($Type):"
    for ($i=0;$i -lt $items.Count;$i++) { Write-Host ('  {0}. [{1}] {2}' -f ($i+1),$items[$i].Type,$items[$i].Name) }
    while ($true) {
        $answer = Read-Host "Select environment [1-$($items.Count)]"
        $index = 0
        if ([int]::TryParse($answer,[ref]$index) -and $index -ge 1 -and $index -le $items.Count) { return $items[$index-1] }
        Write-Warning 'Invalid selection.'
    }
}
function Get-WinPythonMother {
    param([string]$VenvPath)
    $cfg = Join-Path $VenvPath 'pyvenv.cfg'
    $basePythonHome = $null
    foreach ($line in @(Get-Content -LiteralPath $cfg -ErrorAction Stop)) {
        if ($line -match '^\s*home\s*=\s*(.*?)\s*$') { $basePythonHome = $Matches[1]; break }
    }
    if (-not $basePythonHome) { return $null }
    $exe = Join-Path $basePythonHome 'python.exe'
    if (-not (Test-Path -LiteralPath $exe)) { return $null }
    $pythonDir = (Resolve-Path -LiteralPath $basePythonHome).Path
    return [pscustomobject]@{Python=$exe;PythonDir=$pythonDir;Root=(Split-Path -Parent $pythonDir)}
}

# Environment-specific language libraries; executable installations remain centralized.
function Set-WinPythonLanguageLibraries([string]$Python,[ValidateSet('','R','ruby','julia','octave')][string]$Language='') {
    # Legacy callers (launch, selection, refresh) must not create language folders.
    $settings = @{PYDEVD_DISABLE_FILE_VALIDATION='1'}
    if ($Language -in @('julia','octave')) {
        $base = (& $Python -c 'import sys; print(sys.prefix)' | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $base -PathType Container)) { throw 'Cannot resolve selected Python prefix.' }
        $group = if (Test-Path -LiteralPath (Join-Path $base 'pyvenv.cfg')) { $base } else { Split-Path -Parent $base }
        $root = Join-Path $group 'language_packages'
        if ($Language -eq 'julia') {
            $paths = Get-WinPythonPaths
            $sharedJulia = Join-Path $paths.JULIA_INSTALL_PATH '.Julia'
            # Use the same version-specific global project as Julia REPL.
            # Existing local Julia projects are preserved but no longer used.
            $settings['JULIA_DEPOT_PATH'] = $sharedJulia
            $settings['JULIA_PROJECT'] = '@v#.#'
            # Inherit the native Julia LOAD_PATH; do not override it here.
        } else {
            # No per-WinPython Octave package directory.
            # The kernel's inline_toolkit trait persists when %plot changes settings.
            # Do not write a global or distribution-specific Octave startup file.

        }
    }
    foreach ($key in $settings.Keys) { [Environment]::SetEnvironmentVariable($key,[string]$settings[$key],'Process') }
    return $settings
}
# Prioritize the selected interpreter and console scripts in this process only.
function Set-WinPythonProcessPath([string]$Python) {
    $pythonDir = Split-Path -Parent (Resolve-Path -LiteralPath $Python -ErrorAction Stop).Path
    $preferred = @($pythonDir)
    $scripts = Join-Path $pythonDir 'Scripts'
    if (Test-Path -LiteralPath $scripts -PathType Container) { $preferred += $scripts }
    # VENV python.exe is already inside Scripts; do not add Scripts\Scripts.
    $remaining = @($env:PATH -split ';' | Where-Object {
        $_ -and ($preferred -notcontains $_.Trim('"').TrimEnd('\'))
    })
    $env:PATH = (@($preferred) + $remaining) -join ';'
}

function Set-WinPythonLocalJupyter([string]$Python) {
    Set-WinPythonProcessPath $Python
    $prefix = (& $Python -c 'import sys; print(sys.prefix)' | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $prefix) { throw 'Cannot resolve Python prefix.' }
    $env:JUPYTER_CONFIG_DIR = Join-Path $prefix 'etc\jupyter'
    $env:JUPYTER_CONFIG_PATH = $env:JUPYTER_CONFIG_DIR
    $env:JUPYTER_DATA_DIR = Join-Path $prefix 'share\jupyter'
    $env:JUPYTER_PATH = $env:JUPYTER_DATA_DIR
    $env:JUPYTER_RUNTIME_DIR = Join-Path $prefix 'runtime\jupyter'
    $env:IPYTHONDIR = Join-Path $prefix 'etc\ipython'
    $env:JUPYTERLAB_SETTINGS_DIR = Join-Path $prefix 'etc\jupyter\lab\user-settings'
    $env:JUPYTERLAB_WORKSPACES_DIR = Join-Path $prefix 'etc\jupyter\lab\workspaces'
    $env:PYTHONNOUSERSITE = '1'
    foreach ($dir in @($env:JUPYTER_RUNTIME_DIR,$env:IPYTHONDIR,$env:JUPYTERLAB_SETTINGS_DIR,$env:JUPYTERLAB_WORKSPACES_DIR)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    foreach ($dir in @($env:JUPYTER_CONFIG_DIR,(Join-Path $env:JUPYTER_DATA_DIR 'kernels'))) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
}

# Legacy selection and Python execution interfaces.
# Phase 2 shared helpers; bounded search, no recursive package scans.
function Select-WinPython {
 param([string]$Root='')
 $Root = Resolve-WinPythonRoot $Root
 Write-Host "Searching for WinPython environments in $Root ..."
 $items=@(Get-WinPythonInstallations -Root $Root)
 if($items.Count -eq 0){throw "No environments found under $Root"}
 for($i=0;$i -lt $items.Count;$i++){Write-Host ('[{0}] {1,-6} {2}' -f ($i+1),$items[$i].Type,$items[$i].Python)}
 $choice=Read-Host 'Select distribution number (Enter to cancel)'
 if([string]::IsNullOrWhiteSpace($choice)){throw 'Selection cancelled'}
 $num=0
 if(-not [int]::TryParse($choice,[ref]$num) -or $num -lt 1 -or $num -gt $items.Count){throw 'Invalid selection'}
 $item=$items[$num-1]
 return [pscustomobject]@{Name=$item.Name;Path=$item.Python;Root=$item.Directory;Type=$item.Type}
}
function Invoke-Python {param([string]$Python,[string[]]$Arguments)
 & $Python @Arguments
 if($LASTEXITCODE -ne 0){throw "Python command failed (exit $LASTEXITCODE): $($Arguments -join ' ')"}
}


#region Shared Jupyter kernel management engine
function WinPyKernel-Find-Environments([string]$Root) {
    Get-WinPythonInstallations -Root $Root | ForEach-Object { [pscustomobject]@{Name=$_.Name;Kind=$_.Type;Python=$_.Python;Directory=$_.Directory} }
}

function WinPyKernel-Invoke-PythonJson([string]$Python, [string]$Code) {
    # stdin preserves quotes; output is a single JSON document
    $env:PYDEVD_DISABLE_FILE_VALIDATION = '1'
    $result = @($Code | & $Python -)
    if ($LASTEXITCODE -ne 0) { throw "Python error: $($result -join [Environment]::NewLine)" }
    $json = ($result | Out-String).Trim()
    if (-not $json) { throw 'Python returned no JSON.' }
    return ($json | ConvertFrom-Json)
}

function WinPyKernel-Set-LocalKernelConfiguration([string]$Python) {
    $code = @'
import sys, re
from pathlib import Path
prefix = Path(sys.prefix)
root = prefix / 'share' / 'jupyter' / 'kernels'
root.mkdir(parents=True, exist_ok=True)
config = prefix / 'etc' / 'jupyter'
config.mkdir(parents=True, exist_ok=True)
start = '# BEGIN WINPYTHON LOCAL KERNELS'
end = '# END WINPYTHON LOCAL KERNELS'
block = '# BEGIN WINPYTHON LOCAL KERNELS\nimport sys as _winpy_sys\nfrom pathlib import Path as _WinPyPath\nfrom jupyter_client.kernelspec import KernelSpecManager as _WinPyKSM\n_winpy_root = _WinPyPath(_winpy_sys.prefix) / "share" / "jupyter" / "kernels"\n_winpy_allowed = {p.name.lower() for p in _winpy_root.iterdir() if p.is_dir() and (p / "kernel.json").is_file()} if _winpy_root.is_dir() else set()\n_winpy_traits = _WinPyKSM.class_traits(config=True)\nif "allowed_kernelspecs" in _winpy_traits:\n    c.KernelSpecManager.allowed_kernelspecs = _winpy_allowed or {"python3"}\nelif "whitelist" in _winpy_traits:\n    c.KernelSpecManager.whitelist = _winpy_allowed or {"python3"}\nelse:\n    raise RuntimeError("No supported kernel whitelist trait")\n# Restrict actual lookup, including duplicate names in shared directories.\nclass _WinPyLocalKernelSpecManager(_WinPyKSM):\n    def __init__(self, **kwargs):\n        kwargs["kernel_dirs"] = [str(_winpy_root)]\n        super().__init__(**kwargs)\ntry:\n    from jupyter_server.serverapp import ServerApp as _WinPyServer\nexcept ImportError:\n    _WinPyServer = None\nif _WinPyServer is not None:\n    c.ServerApp.kernel_spec_manager_class = _WinPyLocalKernelSpecManager\n    if "websocket_ping_interval" in _WinPyServer.class_traits(config=True) and "websocket_ping_timeout" in _WinPyServer.class_traits(config=True):\n        c.ServerApp.websocket_ping_interval = 30\n        c.ServerApp.websocket_ping_timeout = 30\n# END WINPYTHON LOCAL KERNELS\n'
for name in ('jupyter_notebook_config.py', 'jupyter_server_config.py', 'jupyter_lab_config.py'):
    path = config / name
    text = path.read_text(encoding='utf-8-sig') if path.exists() else ''
    updated = re.sub(re.escape(start) + r'.*?' + re.escape(end) + r'\s*', '', text, flags=re.S).rstrip() + '\n\n' + block
    if updated != text:
        if path.exists():
            backup = path.with_name(path.name + '.local-kernels.bak')
            if not backup.exists(): backup.write_bytes(path.read_bytes())
        path.write_text(updated, encoding='utf-8')
    print('[LOCAL CONFIG]', path)
print('[LOCAL KERNELS]', root)
'@
    $code | & $Python - | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Local kernel configuration failed.' }
}

function WinPyKernel-Get-LocalRoot([string]$Python) {
    $code = @'
import json, os, sys
print(json.dumps(os.path.join(sys.prefix, 'share', 'jupyter', 'kernels')))
'@
    return [string](WinPyKernel-Invoke-PythonJson $Python $code)
}

function WinPyKernel-Get-KernelInventory([string]$Python) {
    $code = @'
import json, os, sys
from jupyter_client.kernelspec import KernelSpecManager
m=KernelSpecManager(kernel_dirs=[os.path.join(sys.prefix,'share','jupyter','kernels')])
local=os.path.normcase(os.path.abspath(os.path.join(sys.prefix,'share','jupyter','kernels')))
result=[]
for name, info in sorted(m.get_all_specs().items()):
    location=os.path.abspath(info['resource_dir'])
    is_local=os.path.normcase(os.path.dirname(location)) == local
    result.append(dict(name=name,display=info['spec'].get('display_name',name),language=info['spec'].get('language',''),location=location,scope='LOCAL' if is_local else 'SHARED/OTHER'))
# Include physical local registrations even when a shared name shadows them.
for root in dict.fromkeys([local] + list(m.kernel_dirs)):
  for name in sorted(os.listdir(root)) if os.path.isdir(root) else []:
    location=os.path.abspath(os.path.join(root,name))
    if not os.path.isfile(os.path.join(location,'kernel.json')): continue
    if any(os.path.normcase(x['location']) == os.path.normcase(location) for x in result): continue
    try:
        with open(os.path.join(location,'kernel.json'),encoding='utf-8-sig') as f: spec=json.load(f)
        display=spec.get('display_name',name)
    except Exception: continue
    result.append(dict(name=name,display=display,language=spec.get('language',''),location=location,scope='LOCAL' if os.path.normcase(os.path.dirname(location)) == local else 'SHARED/OTHER'))
print(json.dumps(result))
'@
    $items = WinPyKernel-Invoke-PythonJson $Python $code
    return @($items | Where-Object { $null -ne $_ })
}

function WinPyKernel-Write-Utf8Json([string]$File, [object]$Object) {
    $json = ConvertTo-Json -InputObject $Object -Depth 30
    [IO.File]::WriteAllText($File, $json, (New-Object Text.UTF8Encoding($false)))
}

function WinPyKernel-Get-LanguageChoices([string]$Root, [string[]]$RelativePaths) {
    $items = @()
    if (-not (Test-Path -LiteralPath $Root -PathType Container)) { return @() }
    foreach ($dir in @((Get-Item -LiteralPath $Root)) + @(Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue)) {
        foreach ($relative in $RelativePaths) {
            $exe = Join-Path $dir.FullName $relative
            if (Test-Path -LiteralPath $exe -PathType Leaf) {
                $items += [pscustomobject]@{Label="$($dir.Name) : $exe";Exe=$exe;Home=$dir.FullName;Version=$dir.Name}
                break
            }
        }
    }
    return @($items | Sort-Object Label -Unique)
}

# Resolve the R installation from its executable (bin or bin/x64).
function WinPyKernel-Get-RIsolationEnv([string]$Exe) {
    $dir = Split-Path -Parent $Exe
    if ((Split-Path -Leaf $dir) -in @('x64','i386')) { $dir = Split-Path -Parent $dir }
    if ((Split-Path -Leaf $dir) -ine 'bin') { throw "Unexpected R executable layout: $Exe" }
    $root = (Split-Path -Parent $dir).Replace('\','/')
    foreach ($path in @($root,"$root/library","$root/etc")) {
        if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw "Missing R directory: $path" }
    }
     $settings = @{R_HOME=$root;R_LIBS="$root/library";R_LIBS_USER="$root/library";R_LIBS_SITE="$root/library";R_USER=$root;R_PROFILE_USER="$root/etc/.Rprofile";R_ENVIRON_USER="$root/etc/.Renviron";LANGUAGE="en"}
    # Read the managed OpenBLAS setting for this R installation only.
    $threadFile = Join-Path $root 'etc/openblas_threads.txt'
    if (Test-Path -LiteralPath $threadFile -PathType Leaf) {
        $threads = (Get-Content -LiteralPath $threadFile -Raw).Trim()
        if ($threads -notmatch '^(?:[1-9]|[12][0-9]|3[0-2])$') { throw "Invalid OpenBLAS thread configuration: $threadFile" }
        $settings['OPENBLAS_NUM_THREADS'] = $threads
    }
    return $settings
}

function WinPyKernel-Assert-RSpec($Spec) {
    if ($Spec.language -ine 'R') { return }
    $expected = WinPyKernel-Get-RIsolationEnv $Spec.argv[0]
    foreach ($key in $expected.Keys) {
        $value = if ($Spec.env -is [System.Collections.IDictionary]) { $Spec.env[$key] } else { $Spec.env.$key }
        if (-not $value -or $value -cne $expected[$key]) { throw "R kernel spec has missing or incorrect ${key}: $value" }
    }
}

# Validate the serialized Ruby spec independently of inherited process variables.
function WinPyKernel-Assert-RubySpec($Spec) {
    if ($Spec.language -ine 'ruby') { return }
    $root = (& $Spec.argv[0] -rrubygems -e 'puts Gem.default_dir' | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $root -or -not (Test-Path -LiteralPath $root -PathType Container)) { throw 'Cannot resolve Ruby gem library for spec validation.' }
    foreach ($key in @('GEM_HOME','GEM_PATH')) {
        $value = if ($Spec.env -is [System.Collections.IDictionary]) { $Spec.env[$key] } else { $Spec.env.$key }
        if (-not $value -or $value -cne $root) { throw "Ruby kernel spec has missing or incorrect ${key}: $value (expected $root)" }
    }
}

function WinPyKernel-Register-LocalKernel([string]$Python,[string]$Name,[object]$Spec,[string]$SourcePath,[scriptblock]$ConfirmAction) {
    $root = WinPyKernel-Get-LocalRoot $Python
    $destination = Join-Path $root $Name
    WinPyKernel-Assert-RubySpec $Spec
    WinPyKernel-Assert-RSpec $Spec
    if (Test-Path -LiteralPath $destination) {
        if ((& $ConfirmAction "Local kernel '$Name' already exists. Replace? [y/N]") -notmatch '^[Yy]$') { return $false }
        if ((Get-Item -LiteralPath $destination -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing to replace a linked kernel directory.' }
        if ($SourcePath -and ([IO.Path]::GetFullPath($SourcePath) -ieq [IO.Path]::GetFullPath($destination))) { $SourcePath = '' }
        # Update in place to retain existing resources.
    }
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    if ($SourcePath -and (Test-Path -LiteralPath $SourcePath -PathType Container)) {
        # Copy non-JSON resources such as logos needed by IJulia and IRuby.
        foreach ($file in @(Get-ChildItem -LiteralPath $SourcePath -Force)) {
            if ($file.Name -eq 'kernel.json') { continue }
            Copy-Item -LiteralPath $file.FullName -Destination $destination -Recurse -Force
        }
    }
    $jsonPath = Join-Path $destination 'kernel.json'
    WinPyKernel-Write-Utf8Json $jsonPath $Spec
    if ($Spec.language -ieq 'ruby') {
        $savedSpec = Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json
        WinPyKernel-Assert-RubySpec $savedSpec
        Write-Host "[SAVED RUBY GEM ISOLATION PASSED] $jsonPath" -ForegroundColor Green
    }
    if ($Spec.language -ieq 'R') {
        WinPyKernel-Assert-RSpec (Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json)
        Write-Host "[SAVED R LIBRARY ISOLATION PASSED] $jsonPath" -ForegroundColor Green
    }
    $actual = @(WinPyKernel-Get-KernelInventory $Python | Where-Object { $_.name -eq $Name -and $_.scope -eq 'LOCAL' })
    if ($actual.Count -ne 1) { throw "Local registration was written but is not discoverable: $Name ($destination)" }
    Write-Host "[VERIFIED LOCAL] $Name : $destination" -ForegroundColor Green
    return $true
}

function WinPyKernel-Version-Slug([string]$Name) { return (($Name.ToLowerInvariant() -replace '[^a-z0-9]+','-').Trim('-')) }

function WinPyKernel-Get-RemovableKernels($selected) {
    WinPyKernel-Get-KernelInventory $selected.Python | Where-Object { $_.scope -eq 'LOCAL' -and $_.name -ine 'python3' -and $_.language -match '^(R|Ruby|Julia|Octave)$' }
}

function WinPyKernel-Remove-LocalKernel($selected,$kernel,[Alias("Confirmed")][switch]$ConfirmActioned,[scriptblock]$ConfirmAction) {
    $localRoot = WinPyKernel-Get-LocalRoot $selected.Python
    Write-Host "Kernel: $($kernel.name) / $($kernel.display)"
    if ($kernel.name -ieq 'python3') { Write-Host '[PROTECTED] Default python3 kernel.'; return }
    $actual = [IO.Path]::GetFullPath($kernel.location).TrimEnd('\')
    $parent = [IO.Path]::GetDirectoryName($actual)
    if ($kernel.scope -eq 'LOCAL') {
        if ($parent -ine [IO.Path]::GetFullPath($localRoot).TrimEnd('\')) { throw 'Local kernel path mismatch. Deletion blocked.' }
    } else {
        throw 'Non-local kernel. Deletion blocked.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $actual 'kernel.json') -PathType Leaf)) { throw 'Missing kernel.json. Deletion blocked.' }
    if ([IO.Path]::GetFileName($actual) -ine $kernel.name) { throw 'Kernel name/path mismatch. Deletion blocked.' }
    $directory = Get-Item -LiteralPath $actual -Force
    while ($null -ne $directory) {
        if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked directory in kernel path. Deletion blocked.' }
        $directory = $directory.Parent
    }
    $spec = Get-Content -LiteralPath (Join-Path $actual 'kernel.json') -Raw | ConvertFrom-Json
    if ($spec.language -notmatch '^(R|Ruby|Julia|Octave)$') { Write-Host '[PROTECTED] Not an R, Ruby, Julia or Octave kernel.'; return }
    if (-not $ConfirmActioned -and (& $ConfirmAction "Type DELETE to remove only $actual") -cne 'DELETE') { return }
    Remove-Item -LiteralPath $actual -Recurse -Force
    Write-Host "[REMOVED] $actual" -ForegroundColor Green
}

# Manual uninstall only. Synchronization continues to use Remove-LocalKernel.
function WinPyKernel-Assert-UnlinkedTree([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    $ancestor = $item
    while ($null -ne $ancestor) {
        if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked path blocked: $($ancestor.FullName)" }
        $ancestor = $ancestor.Parent
    }
    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($item.FullName)
    [long]$bytes = 0
    while ($pending.Count -gt 0) {
        foreach ($child in @(Get-ChildItem -LiteralPath ($pending.Pop()) -Force -ErrorAction Stop)) {
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked child blocked: $($child.FullName)" }
            if ($child.PSIsContainer) { $pending.Push($child.FullName) } else { $bytes += $child.Length }
        }
    }
    return $bytes
}

function WinPyKernel-Get-ProtectedLanguageDirectory($selected,[string]$Language) {
    $names = @{r='R';ruby='Ruby';julia='Julia';octave='Octave'}
    if (-not $names.ContainsKey($Language)) { throw 'Unsupported language.' }
    $prefix = (& $selected.Python -c 'import sys; print(sys.prefix)' | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $prefix) { throw 'Cannot resolve Python prefix.' }
    $group = if (Test-Path -LiteralPath (Join-Path $prefix 'pyvenv.cfg')) { $prefix } else { Split-Path -Parent $prefix }
    $group = [IO.Path]::GetFullPath($group).TrimEnd('\')
    if ($group -ine [IO.Path]::GetFullPath($selected.Directory).TrimEnd('\')) { throw 'Environment directory mismatch.' }
    $path = Join-Path (Join-Path $group 'language_packages') $names[$Language]
    $paths = Get-WinPythonPaths
    foreach ($key in @('R_INSTALL_PATH','RUBY_INSTALL_PATH','JULIA_INSTALL_PATH','OCTAVE_INSTALL_PATH')) {
        $protected = [IO.Path]::GetFullPath($paths[$key]).TrimEnd('\')
        if ($path -ieq $protected -or $path.StartsWith($protected+'\',[StringComparison]::OrdinalIgnoreCase) -or $protected.StartsWith($path+'\',[StringComparison]::OrdinalIgnoreCase)) { throw "Shared runtime/depot overlap: $path" }
    }
    return $path
}

function WinPyKernel-UninstallManual($selected,[object[]]$Kernels,[switch]$Complete,[scriptblock]$ConfirmAction) {
    if (-not $Kernels.Count) { return 'No removable kernels.' }
    $inventory = @(WinPyKernel-Get-KernelInventory $selected.Python)
    $dirs = @()
    foreach ($kernel in $Kernels) {
        if ($kernel.scope -ne 'LOCAL' -or $kernel.name -ieq 'python3' -or $kernel.language -notmatch '^(R|Ruby|Julia|Octave)$') { throw 'Protected kernel.' }
        $actual = [IO.Path]::GetFullPath($kernel.location)
        $root = [IO.Path]::GetFullPath((WinPyKernel-Get-LocalRoot $selected.Python)).TrimEnd('\')
        if ([IO.Path]::GetDirectoryName($actual) -ine $root -or [IO.Path]::GetFileName($actual) -ine $kernel.name) { throw 'Kernel path mismatch.' }
        $null = WinPyKernel-Assert-UnlinkedTree $actual
        $spec = Get-Content -LiteralPath (Join-Path $actual 'kernel.json') -Raw -ErrorAction Stop | ConvertFrom-Json
        if ($spec.language -ine $kernel.language) { throw 'Kernel language mismatch.' }
    }
    if ($Complete) {
        foreach ($language in @($Kernels | Select-Object -ExpandProperty language -Unique)) {
            $remaining = @($inventory | Where-Object { $_.language -ieq $language -and $_.name -notin @($Kernels.name) })
            if ($remaining.Count) { throw "Other $language kernels remain. Remove all registrations for this language first, or use kernel-only mode." }
            $path = WinPyKernel-Get-ProtectedLanguageDirectory $selected $language
            if (Test-Path -LiteralPath $path) {
                $bytes = WinPyKernel-Assert-UnlinkedTree $path
                $dirs += [pscustomobject]@{Language=$language;Path=$path;Bytes=$bytes}
            }
        }
    }
    $mode = if ($Complete) { 'COMPLETE uninstall' } else { 'Kernel-only uninstall (packages preserved)' }
    $lines = @("Type DELETE to confirm $mode", "Environment: $($selected.Name)", 'Close all notebooks using these kernels first.', 'Kernel registrations:') + @($Kernels | ForEach-Object {$_.location})
    if ($Complete) { $lines += 'Local package directories (permanent deletion):'; $lines += @($dirs | ForEach-Object { '{0} ({1:N2} MB)' -f $_.Path,($_.Bytes / 1MB) }); $lines += 'Shared runtimes and original language package libraries are preserved. Legacy local packages, if present, are deleted.' }
    $prompt = $lines -join "`r`n"
    Write-Host $prompt
    if ((& $ConfirmAction $prompt) -cne 'DELETE') { return 'Uninstallation cancelled.' }
    foreach ($kernel in $Kernels) {
        $null = WinPyKernel-Assert-UnlinkedTree $kernel.location
        WinPyKernel-Remove-LocalKernel $selected $kernel -Confirmed
        if (Test-Path -LiteralPath $kernel.location) { throw "Kernel removal failed: $($kernel.location)" }
    }
    foreach ($dir in $dirs) {
        $path = WinPyKernel-Get-ProtectedLanguageDirectory $selected $dir.Language
        if ($path -ine $dir.Path) { throw 'Package directory changed.' }
        $null = WinPyKernel-Assert-UnlinkedTree $path
        Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction Stop
        if (Test-Path -LiteralPath $path) { throw "Package directory removal failed: $path" }
        Write-Host "[REMOVED] $path" -ForegroundColor Green
    }
    return "$mode completed: $($Kernels.Count) kernel(s), $($dirs.Count) package directory/directories removed."
}

function WinPyKernel-Install-LanguageKernels($selected,[string]$Target,[switch]$Update,$AutomaticInstall,[scriptblock]$ChooseRuntime,[scriptblock]$ConfirmAction) {
    if ($selected.Kind -ne 'NORMAL') { throw 'Language kernel registration is supported only for NORMAL WinPython environments.' }
    $languages = @(WinPyKernel-Get-LanguageDefinitions)
    $results = @()
    foreach ($lang in $languages | Where-Object { $Target -eq "all" -or $_.Language -eq $Target }) {
        $stage = 'Runtime detection'
        $savedLanguageEnv = @{}
        foreach ($key in @('PYDEVD_DISABLE_FILE_VALIDATION','JULIA_DEPOT_PATH','JULIA_PROJECT','JULIA_LOAD_PATH','OCTAVE_INITFILE','JUPYTER','IJULIA_NODEFAULTKERNEL','R_LIBS','R_LIBS_USER','R_LIBS_SITE','GEM_HOME','GEM_PATH','PATH','WINPY_OCTAVE_PACKAGE_ROOT','R_HOME','R_USER','R_PROFILE_USER','R_ENVIRON_USER','LANGUAGE','OPENBLAS_NUM_THREADS','GEMRC','IRBRC','BUNDLE_USER_HOME')) {
            $savedLanguageEnv[$key] = [Environment]::GetEnvironmentVariable($key,'Process')
        }
        try {
        $versions = if (-not $AutomaticInstall) { @(WinPyKernel-Get-DetectedRuntimes $lang) }
        if (-not $AutomaticInstall -and -not @($versions).Count) { throw "No usable runtime found under $($lang.Root)" }
        $install = if ($AutomaticInstall) { $AutomaticInstall } else { & $ChooseRuntime $lang @($versions) }
        if ($null -eq $install) { $results += [pscustomobject]@{Language=$lang.Title;Status='SKIPPED';Detail='Runtime selection cancelled'}; continue }
        $name = 'winpy-' + $lang.Language.ToLowerInvariant() + '-' + (WinPyKernel-Version-Slug $install.Version)
            $stage = 'Package installation / import'
            $libraryEnv = Set-WinPythonLanguageLibraries $selected.Python $lang.Language
            # Do not inherit obsolete per-WinPython library overrides. Runtime defaults
            # are used for both installation and kernel startup.
            foreach ($key in @('R_LIBS','R_LIBS_USER','R_LIBS_SITE','GEM_HOME','GEM_PATH','WINPY_OCTAVE_PACKAGE_ROOT')) {
                $value = [Environment]::GetEnvironmentVariable($key,'Process')
                if ($value -match '(?i)[\\/]language_packages[\\/]') { [Environment]::SetEnvironmentVariable($key,$null,'Process') }
            }
            $sourcePath = '' 
            if ($lang.Language -eq 'julia') {
                $prefix = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (WinPyKernel-Get-LocalRoot $selected.Python)))
                $env:JUPYTER = Join-Path $prefix 'Scripts\jupyter.exe'
                $env:IJULIA_NODEFAULTKERNEL = '1'
                # Resolve the global project using the selected Julia runtime.
                # Never migrate a local project into the shared environment.
                $projectArg = '--project=' + $libraryEnv['JULIA_PROJECT']
                $project = @(& $install.Exe --startup-file=no $projectArg -e 'println(Base.active_project())')
                if ($LASTEXITCODE -ne 0 -or $project.Count -ne 1 -or -not $project[0]) { throw 'Cannot resolve global Julia project.' }
                Write-Host "[JULIA PROJECT] $($project[0])"
                Write-Host "[JULIA DEPOT] $env:JULIA_DEPOT_PATH"
                # Bootstrap only IJulia when the shared global project is missing or lacks IJulia.
                $projectFile = $project[0].Trim()
                $projectDir = Split-Path -Parent $projectFile
                $libraryEnv['JULIA_PROJECT'] = $projectDir
                $env:JULIA_PROJECT = $projectDir
                $projectArg = '--project=' + $projectDir
                if ($Update) { Write-Host '[JULIA] General package upgrades remain the responsibility of the Julia package installer.' }
                $needsIJulia = -not (Test-Path -LiteralPath $projectFile -PathType Leaf)
                if ($needsIJulia) {
                    Write-Host '[JULIA] Global project missing; initializing with IJulia only.'
                    New-Item -ItemType Directory -Path $projectDir -Force -ErrorAction Stop | Out-Null
                } else {
                    # Inspect direct dependencies without importing or precompiling packages.
                    & $install.Exe --startup-file=no $projectArg -e 'using Pkg; exit(Int(!haskey(Pkg.project().dependencies, \"IJulia\")))' | Out-Host
                    $dependencyExit = $LASTEXITCODE
                    if ($dependencyExit -eq 1) { $needsIJulia = $true }
                    elseif ($dependencyExit -ne 0) { throw 'Cannot inspect global Julia project dependencies.' }
                }
                if ($needsIJulia) {
                    Write-Host '[INSTALL] IJulia in shared global Julia project'
                    & $install.Exe --startup-file=no $projectArg -e 'using Pkg; Pkg.add(\"IJulia\"; preserve=Pkg.PRESERVE_ALL)' | Out-Host
                    if ($LASTEXITCODE -ne 0) { throw 'IJulia installation failed in the global Julia project.' }
                    if (-not (Test-Path -LiteralPath $projectFile -PathType Leaf)) { throw 'Global Julia project was not created.' }
                } else {
                    Write-Host '[JULIA] Reusing existing IJulia; no package upgrade requested.'
                }
                $probe = 'import IJulia; println(pkgversion(IJulia)); println(isdefined(IJulia, :run_kernel) && applicable(IJulia.run_kernel)); println(joinpath(dirname(pathof(IJulia)), \"kernel.jl\"))'
                $info = @(& $install.Exe --startup-file=no $projectArg -e $probe)
                if ($LASTEXITCODE -ne 0) { throw 'IJulia cannot load in the global project. Repair/precompile using the Julia package installer.' }
                if ($info.Count -ne 3 -or $info[1] -notmatch '^(true|false)$') { throw 'Unexpected IJulia probe output.' }
                Write-Host "[IJULIA] Version $($info[0])"
                $juliaArgs = @($install.Exe,'-i','--startup-file=yes','--color=yes',$projectArg)
                if ($info[1] -eq 'true') {
                    Write-Host '[IJULIA] Using run_kernel() startup'
                    $juliaArgs += @('-e','import IJulia; IJulia.run_kernel()','--','{connection_file}')
                } else {
                    $kernelFile = $info[2].Trim()
                    if (-not (Test-Path -LiteralPath $kernelFile -PathType Leaf)) { throw 'Legacy IJulia kernel.jl not found.' }
                    Write-Host '[IJULIA] Using legacy kernel.jl startup'
                    $juliaArgs += @($kernelFile,'{connection_file}')
                }
                $spec = [pscustomobject]@{argv=$juliaArgs;display_name="Julia ($($install.ActualVersion)) [$($selected.Name)]";language='julia'}
            } elseif ($lang.Language -eq 'R') {
                $rSettings = WinPyKernel-Get-RIsolationEnv $install.Exe
                foreach ($key in $rSettings.Keys) {
                    $libraryEnv[$key] = $rSettings[$key]
                    [Environment]::SetEnvironmentVariable($key,$rSettings[$key],'Process')
                }
                Write-Host "[R HOME] $($rSettings.R_HOME)"
                Write-Host "[R LIBRARY] $($rSettings.R_LIBS)"
                # Use the same startup flags as the final kernel; fail on startup overrides.
                $rProbe = 'n <- function(x) normalizePath(x,winslash="/",mustWork=FALSE); h <- n(R.home()); l <- n(file.path(h,"library")); stopifnot(identical(Sys.getenv("LANGUAGE"),"en"),identical(n(Sys.getenv("R_HOME")),h),identical(n(path.expand("~")),h),identical(n(Sys.getenv("R_USER")),h),all(n(Sys.getenv(c("R_LIBS","R_LIBS_USER","R_LIBS_SITE")))==l),identical(n(.libPaths()),l),identical(n(.Library),l),identical(n(Sys.getenv("R_PROFILE_USER")),n(file.path(h,"etc/.Rprofile"))),identical(n(Sys.getenv("R_ENVIRON_USER")),n(file.path(h,"etc/.Renviron"))))'
                & $install.Exe --no-save --no-restore --slave -e ($rProbe.Replace('"','\"')) | Out-Host
                if ($LASTEXITCODE -ne 0) { throw 'Standalone R isolation probe failed.' }
                Write-Host '[STANDALONE R ISOLATION PASSED]'
                $probe = 'quit(status=if(requireNamespace(\"IRkernel\",quietly=TRUE)) 0 else 1)'
                & $install.Exe --no-save --no-restore --slave -e $probe | Out-Host
                if ($LASTEXITCODE -ne 0 -or $Update) {
                    Write-Host '[INSTALL] IRkernel in original R library'
                    & $install.Exe --no-save --no-restore --slave -e 'local({p <- .Library; if(file.access(p,2)!=0) stop(\"Original R library is not writable\"); install.packages(\"IRkernel\",lib=p,repos=\"https://cloud.r-project.org\")})' | Out-Host
                    if ($LASTEXITCODE -ne 0) { throw 'IRkernel installation failed.' }
                    & $install.Exe --no-save --no-restore --slave -e $probe | Out-Host
                    if ($LASTEXITCODE -ne 0) { throw 'IRkernel unavailable after installation.' }
                }
                $spec = [pscustomobject]@{argv=@($install.Exe,'--no-save','--no-restore','--slave','-e','IRkernel::main()','--args','{connection_file}');display_name="R ($($install.ActualVersion)) [$($selected.Name)]";language='R'}
            } elseif ($lang.Language -eq 'ruby') {
                # Resolve the selected Ruby's system gem library, not Gem.dir or user_dir.
                $gemRoot = (& $install.Exe -rrubygems -e 'puts Gem.default_dir' | Out-String).Trim()
                if ($LASTEXITCODE -ne 0 -or -not $gemRoot -or -not (Test-Path -LiteralPath $gemRoot -PathType Container)) { throw 'Cannot resolve original Ruby gem library.' }
                $rubyBin = Split-Path -Parent $install.Exe
                $ucrtBin = Join-Path (Split-Path -Parent $rubyBin) 'msys64\ucrt64\bin'
                # Isolate the selected Ruby gem repository during installation and kernel startup.
                $env:GEM_HOME = $gemRoot
                $env:GEM_PATH = $gemRoot
                $libraryEnv['GEM_HOME'] = $gemRoot
                $libraryEnv['GEM_PATH'] = $gemRoot
                & $install.Exe -rrubygems -e 'abort unless Gem.dir == Gem.default_dir && Gem.path == [Gem.default_dir]'
                if ($LASTEXITCODE -ne 0) { throw 'Ruby gem isolation probe failed.' }
                # Add runtime and native DLL search directories.
                $env:PATH = "$rubyBin;$ucrtBin;$env:PATH"
                $libraryEnv['PATH'] = "$rubyBin;$ucrtBin;" + '${PATH}'
                # Ruby-specific OpenBLAS setting; do not change other kernels.
                $threadFile = Join-Path (Split-Path -Parent $rubyBin) 'etc\openblas_threads.txt'
                $rubyThreads = [Math]::Max(1, [Math]::Min(64, [Environment]::ProcessorCount))
                if (Test-Path -LiteralPath $threadFile) {
                    if (-not [int]::TryParse((Get-Content -LiteralPath $threadFile -Raw).Trim(), [ref]$rubyThreads) -or $rubyThreads -lt 1 -or $rubyThreads -gt 64) { throw "Invalid Ruby thread configuration: $threadFile" }
                }
                $libraryEnv['OPENBLAS_NUM_THREADS'] = "$rubyThreads"
                $libraryEnv['OMP_NUM_THREADS'] = "$rubyThreads"
                Write-Host "[SELECTED RUBY FOLDER] $($install.Home)"
                Write-Host "[RUBY GEM LIBRARY] $gemRoot"
                if (-not (Test-Path -LiteralPath (Join-Path $ucrtBin 'libzmq.dll') -PathType Leaf)) {
                    throw 'ZeroMQ missing. Run ruby_gem_01-essential.rb as Administrator first.'
                }
                & $install.Exe -e 'exit(Gem::Specification.find_all_by_name(%q(iruby)).empty? ? 1 : 0)' | Out-Host
                if ($LASTEXITCODE -ne 0 -or $Update) {
                    Write-Host "[INSTALL] iruby in original Ruby gem library: $gemRoot"
                    & $install.Exe -S gem install iruby --install-dir $gemRoot --no-user-install --no-document | Out-Host
                    if ($LASTEXITCODE -ne 0) { throw 'iruby installation failed. Run the essential Ruby installer as Administrator; user-local fallback is disabled.' }
                }
                & $install.Exe -e 'require %q(ffi-rzmq); require %q(iruby); puts Gem.loaded_specs.fetch(%q(iruby)).full_gem_path' | Out-Host
                if ($LASTEXITCODE -ne 0) { throw 'IRuby or ZeroMQ runtime check failed. Run the essential Ruby installer as Administrator.' }
                # Set UTF-8 at Ruby startup for Jupyter; leave Windows locale unchanged.
                Write-Host '[RUBY ENCODING] UTF-8 (-EUTF-8)'
                $spec = [pscustomobject]@{argv=@($install.Exe,'-EUTF-8','-e','load Gem.bin_path("iruby","iruby")','--','kernel','{connection_file}');display_name="Ruby ($($install.ActualVersion)) [$($selected.Name)]";language='ruby'}
            } else {
                # Avoid pip show stderr warnings becoming terminating PowerShell errors.
                & $selected.Python -c 'import importlib.util,sys; sys.exit(0 if importlib.util.find_spec(\"octave_kernel\") else 1)'
                if ($LASTEXITCODE -ne 0 -or $Update) {
                    Write-Host '[INSTALL] octave_kernel in selected WinPython'
                    & $selected.Python -m pip install --upgrade octave_kernel | Out-Host
                    if ($LASTEXITCODE -ne 0) { throw 'octave_kernel installation failed.' }
                }
                & $selected.Python -c 'import octave_kernel' | Out-Host
                if ($LASTEXITCODE -ne 0) { throw 'octave_kernel import failed.' }
                $kernelArgs = @($selected.Python,'-m','octave_kernel','-f','{connection_file}','--OctaveKernel.load_octaverc=True')
                # Probe using the same executable that will run the kernel.
                $probe = "disp(available_graphics_toolkits()); if any(strcmp(available_graphics_toolkits(), 'gnuplot')); warning('off', 'Octave:gnuplot-graphics'); graphics_toolkit('gnuplot'); disp(graphics_toolkit()); [status, output] = system([char(34), gnuplot_binary(), char(34), ' --version']); disp(output); if status == 0; disp('WINPY_GNUPLOT_OK'); endif; endif;"
                $probeOutput = @(& $install.Exe --no-init-file --quiet --eval $probe)
                $probeExit = $LASTEXITCODE
                $probeOutput | Out-Host
                if ($probeExit -eq 0 -and ($probeOutput -contains 'WINPY_GNUPLOT_OK')) {
                    $kernelArgs += '--OctaveKernel.inline_toolkit=gnuplot'
                    Write-Host '[DEFAULT GRAPHICS TOOLKIT] gnuplot'
                } else {
                    Write-Warning 'gnuplot probe failed; retaining numerical kernel with default graphics.'
                }
                $spec = [pscustomobject]@{argv=$kernelArgs;display_name="Octave ($($install.ActualVersion)) [$($selected.Name)]";language='octave';env=@{OCTAVE_EXECUTABLE=$install.Exe}}
            }
            $kernelEnv = @{}
            foreach ($key in $libraryEnv.Keys) { $kernelEnv[$key] = $libraryEnv[$key] }
            if ($spec.PSObject.Properties['env']) { foreach ($key in $spec.env.Keys) { $kernelEnv[$key] = $spec.env[$key] } }
            $spec | Add-Member -NotePropertyName env -NotePropertyValue $kernelEnv -Force
            $version = WinPyKernel-Get-RuntimeVersion $install.Exe
            $spec | Add-Member -NotePropertyName metadata -NotePropertyValue @{winpython_runtime=@{exe=$install.Exe;version=$version}} -Force
            $stage = 'STARTUP FAILED'
            $testStatus = WinPyKernel-Test-KernelSpec $selected $name $spec
            $stage = 'Registration'
            Write-Host "[KERNEL REGISTRATION START] $name"
            if (WinPyKernel-Register-LocalKernel $selected.Python $name $spec $sourcePath -ConfirmAction $ConfirmAction) {
                Write-Host "[KERNEL REGISTRATION PASSED] $name"
                if ($testStatus -eq 'SUCCESS') {
                    Write-Host '[INSTALL SUCCESS]' -ForegroundColor Green
                    $results += [pscustomobject]@{Language=$lang.Title;Status='SUCCESS';Detail="Live test passed; registered $name"}
                } else {
                    $warningDetail = switch ($testStatus) {
                        'GRAPHICS_WARNING' { 'Octave inline PNG rendering not verified' }
                        'CLEANUP_WARNING' { 'Temporary kernel or log directory required fallback cleanup' }
                        'GRAPHICS_AND_CLEANUP_WARNING' { 'Octave graphics not verified; temporary kernel or log directory required fallback cleanup' }
                        default { 'Unexpected live test status' }
                    }
                    Write-Warning "[INSTALL SUCCESS WITH WARNING] $warningDetail"
                    $results += [pscustomobject]@{Language=$lang.Title;Status='SUCCESS WITH WARNING';Detail="Live test passed; $warningDetail; registered $name"}
                }
                if ($AutomaticInstall) { return $true }
            } else { $results += [pscustomobject]@{Language=$lang.Title;Status='SKIPPED';Detail='Replacement declined'} }
        } catch {
            $detail = "${stage}: $_"
            Write-Warning "$($lang.Title): $detail"
            $results += [pscustomobject]@{Language=$lang.Title;Status='FAILED';Detail=$detail}
        } finally {
            foreach ($key in $savedLanguageEnv.Keys) { [Environment]::SetEnvironmentVariable($key,$savedLanguageEnv[$key],'Process') }
        }
    }
    if ($AutomaticInstall) { return $false }
    return $results
}

function WinPyKernel-Get-LanguageDefinitions {
    return @(
        [pscustomobject]@{Language='julia';Title='Julia';Root=$JuliaRoot;Paths=@('bin\julia.exe')},
        [pscustomobject]@{Language='R';Title='R';Root=$RRoot;Paths=@('bin\R.exe','bin\x64\R.exe')},
        [pscustomobject]@{Language='ruby';Title='Ruby';Root=$RubyRoot;Paths=@('bin\ruby.exe')},
        [pscustomobject]@{Language='octave';Title='Octave';Root=$OctaveRoot;Paths=@('mingw64\bin\octave-cli.exe','mingw64\bin\octave.exe','bin\octave-cli.exe','bin\octave.exe')}
    )
}

function WinPyKernel-Get-RuntimeVersion([string]$Exe) {
    $probe = $Exe
    $name = [IO.Path]::GetFileName($Exe)
    $pattern = '(?m)^\s*(\d+\.\d+(?:\.\d+){0,2})(?:[-+][^\s]+)?\s*$'
    switch -Regex ($name) {
        '^R\.exe$' {
            $dir = Split-Path -Parent $Exe
            $candidates = @((Join-Path $dir 'Rscript.exe'), (Join-Path (Split-Path -Parent $dir) 'Rscript.exe'))
            $probe = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
            if (-not $probe) { throw "Rscript.exe not found beside R runtime: $Exe" }
            $probeArgs = @('--vanilla', '-e', 'cat(as.character(getRversion()))')
            break
        }
        '^ruby\.exe$' {
            $probeArgs = @('-e', 'puts RUBY_VERSION')
            break
        }
        '^julia\.exe$' {
            $probeArgs = @('--startup-file=no', '-e', 'println(VERSION)')
            break
        }
        '^octave(?:-cli)?\.exe$' {
            $dir = Split-Path -Parent $Exe
            $cli = Join-Path $dir 'octave-cli.exe'
            if (Test-Path -LiteralPath $cli -PathType Leaf) { $probe = $cli }
            $probeArgs = @('--version')
            $pattern = '(?im)^\s*(?:GNU\s+)?Octave,?(?:[ \t]+\([^\r\n)]*\))?[ \t]+version\s+(\d+\.\d+(?:\.\d+){0,2})\b'
            break
        }
        default { throw "Unsupported runtime executable: $Exe" }
    }
    # Capture native stderr without treating informational messages as terminating errors.
    $output = @(& { $ErrorActionPreference = 'Continue'; & $probe @probeArgs 2>&1 })
    $exitCode = $LASTEXITCODE
    $versionText = ($output | ForEach-Object { $_.ToString() }) -join "`n"
    if ($exitCode -ne 0) { throw "Version probe failed ($exitCode): $probe`n$versionText" }
    $match = [regex]::Match($versionText, $pattern)
    if (-not $match.Success) { throw "Cannot parse runtime version: $probe`n$versionText" }
    $version = $match.Groups[1].Value
    Write-Host "[RUNTIME VERSION] $Exe : $version"
    return $version
}

function WinPyKernel-Get-DetectedRuntimes($lang) {
    $candidates = @(WinPyKernel-Get-LanguageChoices $lang.Root $lang.Paths)
    if ($lang.Language -eq 'ruby') {
        Write-Host "[RUBY BASE PATH] $($lang.Root)"
        # Discover native RubyInstaller folders, including Ruby34-x64 and Ruby40-x64.
        # Keep support for an explicitly supplied Ruby installation root.
        $candidates = @($candidates | Where-Object {
            $_.Home -ieq $lang.Root.TrimEnd('\','/') -or
            (Split-Path -Leaf $_.Home) -match '^Ruby\d+-x64$'
        })
        foreach ($candidate in $candidates) { Write-Host "[RUBY FOLDER] $($candidate.Home)" }
    }
    $versions = @(foreach ($item in $candidates) {
        try {
            $v = WinPyKernel-Get-RuntimeVersion $item.Exe
            $item | Add-Member -NotePropertyName ActualVersion -NotePropertyValue $v -Force
            $item
        } catch { Write-Warning $_ }
    })
    $versions | Sort-Object @{Expression={[version]$_.ActualVersion};Descending=$true},Exe
}

function WinPyKernel-Get-SyncPlan([switch]$Interactive,[scriptblock]$ChooseRuntime) {
    foreach ($lang in @(WinPyKernel-Get-LanguageDefinitions)) {
        $versions = @(WinPyKernel-Get-DetectedRuntimes $lang)
        if (-not $versions.Count) { Write-Warning "No usable $($lang.Title) runtime; existing kernels retained."; continue }
        $chosen = if ($Interactive) { & $ChooseRuntime $lang $versions } else { $versions[0] }
        if ($null -ne $chosen) { [pscustomobject]@{Language=$lang.Language;Install=$chosen;Available=$versions} }
    }
}

function WinPyKernel-Show-SyncStatus($selected,$plan) {
    Write-Host "`n[ENVIRONMENT] $($selected.Name) [$($selected.Kind)]"
    $inventory = @(WinPyKernel-Get-RemovableKernels $selected)
    foreach ($entry in $plan) {
        $latest = $entry.Install
        $items = @($inventory | Where-Object { $_.language -eq $entry.Language })
        Write-Host "[$($entry.Language)] Target runtime: $($latest.ActualVersion) : $($latest.Exe)"
        foreach ($runtime in $entry.Available) { Write-Host "  Available: $($runtime.ActualVersion) : $($runtime.Exe)" }
        if (-not $items.Count) { Write-Host '  MISSING'; continue }
        foreach ($kernel in $items) {
            try {
                $spec = Get-Content -LiteralPath (Join-Path $kernel.location 'kernel.json') -Raw | ConvertFrom-Json
                $exe = if ($entry.Language -eq 'octave') { $spec.env.OCTAVE_EXECUTABLE } else { $spec.argv[0] }
                $recorded = $null
                if ($spec.PSObject.Properties['metadata'] -and $spec.metadata -and $spec.metadata.PSObject.Properties['winpython_runtime'] -and $spec.metadata.winpython_runtime -and $spec.metadata.winpython_runtime.PSObject.Properties['version']) { $recorded = $spec.metadata.winpython_runtime.version }
                $status = if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) {'BROKEN PATH'} elseif ($exe -ine $latest.Exe) {'OTHER RUNTIME'} elseif (-not $recorded) {'VERSION NOT RECORDED'} elseif ($recorded -ne $latest.ActualVersion) {'VERSION CHANGED'} else {'CURRENT RUNTIME'}
                Write-Host "  $($kernel.name): $status (recorded: $recorded)"
            } catch { Write-Warning "Cannot inspect $($kernel.name): $_" }
        }
    }
}

function WinPyKernel-Remove-TestDirectory([string]$Path) {
    # Only remove our own GUID-named, marked directories; never traverse junctions.
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($item.Name -notmatch '^test-[0-9a-f]{32}$' -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
        $marker = Join-Path $Path '.winpython-test'
        if (-not (Test-Path -LiteralPath $marker -PathType Leaf)) { return $false }
        if ((Get-Item -LiteralPath $marker -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
        if ([IO.File]::ReadAllText($marker) -ne 'WinPython-KernelTest-v1') { return $false }
        # Inspect one level at a time, without following reparse points.
        $pending = New-Object 'System.Collections.Generic.Stack[string]'
        $pending.Push($Path)
        while ($pending.Count -gt 0) {
            foreach ($child in @(Get-ChildItem -LiteralPath ($pending.Pop()) -Force -ErrorAction Stop)) {
                if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
                if ($child.PSIsContainer) { $pending.Push($child.FullName) }
            }
        }
        # Keep the marker until all other entries have been removed, so retries work.
        foreach ($child in @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop)) {
            if ($child.Name -notin @('.winpython-test','.finished')) { Remove-Item -LiteralPath $child.FullName -Recurse -Force -ErrorAction Stop }
        }
        if (Test-Path -LiteralPath (Join-Path $Path '.finished')) { Remove-Item -LiteralPath (Join-Path $Path '.finished') -Force -ErrorAction Stop }
        Remove-Item -LiteralPath $marker -Force -ErrorAction Stop
        Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
        return $true
    } catch { return $false }
}

function WinPyKernel-Test-KernelSpec($selected,[string]$Name,$Spec) {
    # Stage outside the real kernel directory; never replace a working spec before testing.
    $testRoot = Join-Path ([IO.Path]::GetTempPath()) 'WinPython-KernelTest'
    New-Item -ItemType Directory -Path $testRoot -Force -ErrorAction Stop | Out-Null
    if ((Get-Item -LiteralPath $testRoot -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unsafe kernel test root.' }
    # Only retry directories explicitly marked as finished by a previous test.
    foreach ($previous in @(Get-ChildItem -LiteralPath $testRoot -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($previous.Name -notmatch '^test-[0-9a-f]{32}$' -or ($previous.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
        $finished = Join-Path $previous.FullName '.finished'
        if (Test-Path -LiteralPath $finished -PathType Leaf) {
            if (WinPyKernel-Remove-TestDirectory $previous.FullName) { Write-Host "[PREVIOUS TEST DIRECTORY CLEANED] $($previous.FullName)" }
        }
    }
    $temp = Join-Path $testRoot ('test-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path (Join-Path $temp $Name) -Force -ErrorAction Stop | Out-Null
    [IO.File]::WriteAllText((Join-Path $temp '.winpython-test'), 'WinPython-KernelTest-v1')
    $directoryWarning = $false
    $old = $env:WINPY_TEST_KERNEL_ROOT
    $oldName = $env:WINPY_TEST_KERNEL_NAME
    try {
        $testSpecPath = Join-Path (Join-Path $temp $Name) 'kernel.json'
        WinPyKernel-Write-Utf8Json $testSpecPath $Spec
        WinPyKernel-Assert-RubySpec (Get-Content -LiteralPath $testSpecPath -Raw | ConvertFrom-Json)
        WinPyKernel-Assert-RSpec (Get-Content -LiteralPath $testSpecPath -Raw | ConvertFrom-Json)
        $env:WINPY_TEST_KERNEL_ROOT = $temp
        $env:WINPY_TEST_KERNEL_NAME = $Name
        $code = @'
import os
import sys
import asyncio
import base64
from jupyter_client.kernelspec import KernelSpecManager

# Scope the selector loop to this short-lived test process, without deprecated policies.
loop = asyncio.SelectorEventLoop() if sys.platform == 'win32' else asyncio.new_event_loop()
asyncio.set_event_loop(loop)

async def main():
    from jupyter_client import AsyncKernelManager
    m = AsyncKernelManager(kernel_name=os.environ['WINPY_TEST_KERNEL_NAME'], kernel_spec_manager=KernelSpecManager(kernel_dirs=[os.environ['WINPY_TEST_KERNEL_ROOT']]))
    c = None
    graphics_warning = False
    cleanup_warning = False
    try:
        # Do not let inherited GEM_HOME/GEM_PATH hide a missing spec setting.
        if m.kernel_spec.language.lower() == 'ruby':
            os.environ.pop('GEM_HOME', None)
            os.environ.pop('GEM_PATH', None)
        if m.kernel_spec.language.lower() == 'r':
            for key in ('R_HOME', 'R_LIBS', 'R_LIBS_USER', 'R_LIBS_SITE', 'R_USER', 'R_PROFILE_USER', 'R_ENVIRON_USER', 'LANGUAGE'):
                os.environ.pop(key, None)
        await asyncio.wait_for(m.start_kernel(), timeout=180)
        c = m.client()
        c.start_channels()
        await c.wait_for_ready(timeout=180)
        reply = await c.execute_interactive('1+1', timeout=60)
        if reply['content']['status'] != 'ok':
            raise RuntimeError(str(reply['content']))
        print('[NUMERICAL TEST PASSED]')
        if m.kernel_spec.language.lower() == 'julia':
            command = ' @assert normpath(Base.active_project()) == normpath(joinpath(ENV["JULIA_PROJECT"], "Project.toml")); @assert normpath(first(DEPOT_PATH)) == normpath(ENV["JULIA_DEPOT_PATH"]); @assert !isempty(LOAD_PATH); println(LOAD_PATH); println(Base.active_project()); println(DEPOT_PATH)'
            reply = await c.execute_interactive(command, timeout=60)
            if reply['content']['status'] != 'ok':
                raise RuntimeError('Julia global environment verification failed: ' + str(reply['content']))
            print('[JULIA GLOBAL ENVIRONMENT TEST PASSED]')
        if m.kernel_spec.language.lower() == 'ruby':
            command = 'require "rubygems"; root = Gem.default_dir; raise "Gem isolation failed" unless ENV["GEM_HOME"] == root && ENV["GEM_PATH"] == root && Gem.dir == root && Gem.path == [root]; puts Gem.path.inspect'
            reply = await c.execute_interactive(command, timeout=60)
            if reply['content']['status'] != 'ok':
                raise RuntimeError('Ruby gem isolation verification failed: ' + str(reply['content']))
            print('[RUBY GEM ISOLATION TEST PASSED]')
        if m.kernel_spec.language.lower() == 'r':
            command = 'n <- function(x) normalizePath(x,winslash="/",mustWork=FALSE); h <- n(R.home()); l <- n(file.path(h,"library")); stopifnot(identical(Sys.getenv("LANGUAGE"),"en"),identical(n(Sys.getenv("R_HOME")),h),identical(n(path.expand("~")),h),identical(n(Sys.getenv("R_USER")),h),all(n(Sys.getenv(c("R_LIBS","R_LIBS_USER","R_LIBS_SITE")))==l),identical(n(.libPaths()),l),identical(n(.Library),l),identical(n(Sys.getenv("R_PROFILE_USER")),n(file.path(h,"etc/.Rprofile"))),identical(n(Sys.getenv("R_ENVIRON_USER")),n(file.path(h,"etc/.Renviron"))))'
            reply = await c.execute_interactive(command, timeout=60)
            if reply['content']['status'] != 'ok':
                raise RuntimeError('R isolation verification failed: ' + str(reply['content']))
            print('[R LIBRARY ISOLATION TEST PASSED]')
        print('[LIVE TEST PASSED]')
        if m.kernel_spec.language.lower() == 'octave':
            images = []
            errors = []
            streams = []
            def capture(msg):
                content = msg.get('content', {})
                kind = msg.get('msg_type', msg.get('header', {}).get('msg_type'))
                if kind in ('display_data', 'execute_result', 'update_display_data'):
                    png = content.get('data', {}).get('image/png')
                    if png and base64.b64decode(png).startswith(b'\x89PNG\r\n\x1a\n'):
                        images.append(png)
                if kind == 'error':
                    errors.append(str(content))
                if kind == 'stream':
                    streams.append(content.get('text', ''))
                    print(content.get('text', ''), end='')
            try:
                if "--OctaveKernel.inline_toolkit=gnuplot" not in m.kernel_spec.argv:
                    raise RuntimeError("gnuplot executable probe did not pass")
                for command, timeout in [
                    ("assert(strcmp(graphics_toolkit(), 'gnuplot')); disp('WINPY_GNUPLOT_DEFAULT_OK');", 60),
                    ('%plot inline:gnuplot -w 400 -h 300 -f png', 60),
                    ("assert(strcmp(graphics_toolkit(), 'gnuplot')); disp('WINPY_GNUPLOT_DEFAULT_OK');", 60),
                    ("close all; f = figure('visible', 'off'); graphics_toolkit(f, 'gnuplot'); plot(1:3, [1 4 9]); drawnow();", 120),
                    ("close all; f = figure('visible', 'off'); graphics_toolkit(f, 'gnuplot'); plot(1:3, [9 4 1]); drawnow();", 120),
                ]:
                    streams.clear()
                    previous_images = len(images)
                    reply = await c.execute_interactive(command, timeout=timeout, output_hook=capture)
                    if reply['content']['status'] != 'ok' or errors:
                        raise RuntimeError(str(errors or reply['content']))
                    if 'WINPY_GNUPLOT_DEFAULT_OK' in command and 'WINPY_GNUPLOT_DEFAULT_OK' not in ''.join(streams):
                        raise RuntimeError('gnuplot default toolkit not verified')
                    if 'figure(' in command and len(images) == previous_images:
                        raise RuntimeError('No valid image/png received for test figure.')
                if len(images) < 2:
                    raise RuntimeError('Two consecutive inline PNG plots were not verified.')
                print('[OCTAVE INLINE PNG TEST PASSED]')
            except Exception as exc:
                graphics_warning = True
                print('[WARNING] Octave inline PNG rendering could not be verified: ' + str(exc))
    finally:
        print('[KERNEL SHUTDOWN START]', flush=True)
        try:
            if m.has_kernel:
                await asyncio.wait_for(m.shutdown_kernel(now=True), timeout=15)
            print('[KERNEL SHUTDOWN PASSED]', flush=True)
        except Exception as exc:
            cleanup_warning = True
            print('[KERNEL SHUTDOWN FAILED OR TIMEOUT] ' + repr(exc), flush=True)
            provisioner = m.provisioner
            if provisioner is None:
                raise RuntimeError('Cannot identify temporary kernel for cleanup') from exc
            if await asyncio.wait_for(provisioner.poll(), timeout=5) is None:
                await asyncio.wait_for(provisioner.kill(restart=False), timeout=10)
                await asyncio.wait_for(provisioner.wait(), timeout=10)
            print('[FORCED KERNEL TERMINATION PASSED]', flush=True)
        finally:
            if c is not None:
                print('[CHANNEL CLEANUP START]', flush=True)
                c.stop_channels()
                print('[CHANNEL CLEANUP PASSED]', flush=True)
    return graphics_warning, cleanup_warning

# This dedicated worker has already shut down its kernel and channels when
# main returns. Avoid loop.close() and interpreter finalizers that may hang.
try:
    graphics_warning, cleanup_warning = loop.run_until_complete(main())
except BaseException:
    import traceback
    traceback.print_exc()
    print('[TEST PROCESS FAILED]', flush=True)
    sys.stdout.flush()
    sys.stderr.flush()
    os._exit(1)
exit_code = 12 if graphics_warning and cleanup_warning else 11 if cleanup_warning else 10 if graphics_warning else 0
print(f'[TEST PROCESS EXIT] code={exit_code}', flush=True)
sys.stdout.flush()
sys.stderr.flush()
os._exit(exit_code)
'@
        # Run the test in a supervised child process. A synchronous channel cleanup
        # can block the event loop, so asyncio timeouts alone are insufficient.
        $worker = Join-Path $temp 'live_test.py'
        [IO.File]::WriteAllText($worker, $code, (New-Object System.Text.UTF8Encoding($false)))
        $supervisor = @'
import os
import subprocess
import sys

def publish_result(code):
    path = sys.argv[2]
    with open(path + '.tmp', 'w', encoding='ascii') as f:
        f.write(str(code))
        f.flush()
        os.fsync(f.fileno())
    os.replace(path + '.tmp', path)

worker = subprocess.Popen([sys.executable, '-u', sys.argv[1]])
try:
    exit_code = worker.wait(timeout=720)
    publish_result(exit_code)
    print(f'[SUPERVISOR EXIT] worker code={exit_code}', flush=True)
    sys.stdout.flush()
    sys.stderr.flush()
    os._exit(exit_code)
except subprocess.TimeoutExpired:
    print('[LIVE TEST HARD TIMEOUT] Terminating temporary test process tree.', flush=True)
    try:
        if os.name == 'nt':
            subprocess.run(['taskkill.exe', '/PID', str(worker.pid), '/T', '/F'], timeout=15, check=True)
        else:
            worker.kill()
        worker.wait(timeout=10)
    except Exception as exc:
        print('[CLEANUP FAILED] ' + repr(exc), flush=True)
    sys.stdout.flush()
    sys.stderr.flush()
    os._exit(1)
'@
        $supervisorPath = Join-Path $temp 'supervisor.py'
        [IO.File]::WriteAllText($supervisorPath, $supervisor, (New-Object System.Text.UTF8Encoding($false)))
        # Avoid native-command pipes: descendants can retain inherited pipe handles.
        $stdoutPath = Join-Path $temp 'live_stdout.log'
        $stderrPath = Join-Path $temp 'live_stderr.log'
        $resultPath = Join-Path $temp 'live_result.txt'
        $arguments = '-u "{0}" "{1}" "{2}"' -f $supervisorPath, $worker, $resultPath
        $process = $null
        $readers = @{}
        $testExit = 1
        $directoryWarning = $false
        $clock = [Diagnostics.Stopwatch]::StartNew()
        try {
            Write-Host '[LIVE TEST PROCESS START]'
            $process = Start-Process -FilePath $selected.Python -ArgumentList $arguments -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath -NoNewWindow -PassThru -ErrorAction Stop
            Write-Host "[LIVE TEST PROCESS PID] $($process.Id)"
            # Read regular files, never wait for EOF on an inherited pipe.
            $drainLogs = {
                foreach ($path in @($stdoutPath, $stderrPath)) {
                    if (-not $readers.ContainsKey($path) -and (Test-Path -LiteralPath $path)) {
                        $stream = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
                        $readers[$path] = New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)
                    }
                    if ($readers.ContainsKey($path)) {
                        $chunk = $readers[$path].ReadToEnd()
                        if ($chunk.Length -gt 0) { Write-Host $chunk -NoNewline }
                    }
                }
            }
            while (-not $process.HasExited) {
                & $drainLogs
                if ($clock.Elapsed.TotalSeconds -ge 750) {
                    throw 'PowerShell live test timeout (750 seconds).'
                }
                Start-Sleep -Milliseconds 250
                $process.Refresh()
            }
            & $drainLogs
            if (-not $process.WaitForExit(5000)) { throw 'Supervisor termination not confirmed.' }
            $process.Refresh()
            $nativeExit = $process.ExitCode
            if (-not (Test-Path -LiteralPath $resultPath -PathType Leaf)) { throw 'Supervisor result file missing; existing registration retained.' }
            $resultText = [IO.File]::ReadAllText($resultPath).Trim()
            $verifiedExit = 0
            if (-not [int]::TryParse($resultText, [ref]$verifiedExit)) { throw 'Invalid supervisor result; existing registration retained.' }
            if ($null -ne $nativeExit -and $nativeExit -ne $verifiedExit) { throw 'Supervisor exit code mismatch; existing registration retained.' }
            $testExit = $verifiedExit
            Write-Host "[LIVE TEST RESULT VERIFIED] code=$testExit"
        } finally {
            if ($null -ne $process) {
                if (-not $process.HasExited) {
                    Write-Warning 'Terminating only the temporary test process tree.'
                    $killer = $null
                    try {
                        $killer = Start-Process -FilePath "$env:SystemRoot\System32\taskkill.exe" -ArgumentList @('/PID', [string]$process.Id, '/T', '/F') -NoNewWindow -PassThru -ErrorAction Stop
                        if (-not $killer.WaitForExit(15000)) { $killer.Kill(); Write-Warning 'Process tree termination timed out.' }
                        elseif ($killer.ExitCode -ne 0) { Write-Warning "Process tree termination returned $($killer.ExitCode)." }
                    } catch { Write-Warning "Process tree cleanup failed: $_" }
                    finally { if ($null -ne $killer) { $killer.Dispose() } }
                    if (-not $process.WaitForExit(10000)) { Write-Warning 'Temporary supervisor still running.' }
                }
                $process.Dispose()
            }
            foreach ($reader in $readers.Values) { try { $reader.Dispose() } catch { Write-Warning "Log reader disposal: $_" } }
            $readers.Clear()
            $process = $null
        }
        Write-Host "[LIVE TEST PROCESS RETURNED] Exit code: $testExit"
        if ($testExit -notin @(0,10,11,12)) { throw 'Live kernel test or cleanup failed; existing registration retained.' }
    } finally {
        $env:WINPY_TEST_KERNEL_ROOT = $old
        $env:WINPY_TEST_KERNEL_NAME = $oldName
        Write-Host '[TEST DIRECTORY CLEANUP START]'
        # Mark only after the test has finished; failed cleanup is not a kernel failure.
        try { [IO.File]::WriteAllText((Join-Path $temp '.finished'), 'finished') } catch { Write-Warning "Cannot mark test directory: $_" }
        for ($attempt = 1; $attempt -le 5; $attempt++) {
            if (WinPyKernel-Remove-TestDirectory $temp) {
                Write-Host '[TEST DIRECTORY CLEANUP PASSED]'
                break
            }
            if ($attempt -eq 5) {
                $directoryWarning = $true
                Write-Warning "[CLEANUP WARNING] Temporary directory retained: $temp"
            } else { Start-Sleep -Milliseconds 1000 }
        }
    }
    # Directory cleanup warnings are separate from actual kernel test status.
    if ($testExit -eq 10) { return 'GRAPHICS_WARNING' }
    if ($testExit -eq 11) { return 'CLEANUP_WARNING' }
    if ($testExit -eq 12) { return 'GRAPHICS_AND_CLEANUP_WARNING' }
    return 'SUCCESS'
}

function WinPyKernel-Sync-Environments($environments,$plan,[scriptblock]$ConfirmAction) {
    if (-not @($plan).Count) { Write-Warning 'No usable runtimes detected.'; return }
    $environments = @($environments | Where-Object { $_.Kind -eq 'NORMAL' })
    if (-not $environments.Count) { Write-Warning 'No NORMAL environments selected.'; return }
    foreach ($item in $environments) { try { WinPyKernel-Show-SyncStatus $item $plan } catch { Write-Warning $_ } }
    if ((& $ConfirmAction 'Install/update selected language kernels in these environments? [y/N]') -notmatch '^[Yy]$') { return }
    foreach ($item in $environments) {
        try {
            Set-WinPythonLocalJupyter $item.Python
            & $item.Python -c 'import jupyter_client, ipykernel'
            if ($LASTEXITCODE -ne 0) {
                & $item.Python -m pip install jupyter_client ipykernel | Out-Host
                if ($LASTEXITCODE -ne 0) { throw 'Jupyter dependencies installation failed.' }
            }
            WinPyKernel-Set-LocalKernelConfiguration $item.Python
            foreach ($entry in $plan) {
                try {
                    $ok = WinPyKernel-Install-LanguageKernels $item $entry.Language -Update -AutomaticInstall $entry.Install -ConfirmAction $ConfirmAction
                    if (-not $ok) { Write-Warning 'Replacement not completed; old registrations retained.'; continue }
                    $name = 'winpy-' + $entry.Language.ToLowerInvariant() + '-' + (WinPyKernel-Version-Slug $entry.Install.Version)
                    $obsolete = @(WinPyKernel-Get-RemovableKernels $item | Where-Object { $_.language -eq $entry.Language -and $_.name -ne $name -and $_.name -like "winpy-$($entry.Language)-*" })
                    foreach ($kernel in $obsolete) { WinPyKernel-Remove-LocalKernel $item $kernel -ConfirmAction $ConfirmAction }
                } catch { Write-Warning $_ }
            }
            WinPyKernel-Show-SyncStatus $item $plan
        } catch { Write-Warning "$($item.Name): $_" }
    }
}

function WinPyKernel-Show-Kernels($selected) {
    $inventory = @(WinPyKernel-Get-KernelInventory $selected.Python)
    foreach ($language in @('python','R','Ruby','Julia','Octave')) {
        $matchesLocal = @($inventory | Where-Object { $_.scope -eq 'LOCAL' -and $_.language -eq $language })
        Write-Host ("  {0}: {1}" -f $language, $(if ($matchesLocal.Count) { ($matchesLocal.name -join ', ') } else { 'No local registration' }))
    }
    $inventory | ForEach-Object { Write-Host "[$($_.scope)] $($_.name): $($_.location)" }
}

#endregion
