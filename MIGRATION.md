# Julia installer migration

Keep the existing Git repository root and Git maintenance files. Back up or commit pending changes first. Copy these directories into the repository and remove the old root copies of relocated files. Do not remove .git or GitHub configuration.

Run Windows entry points from an elevated PowerShell, for example `& ".\windows\Julia pkg install_all-ps1.bat"` when a package installation is actually needed. Do not reinstall packages merely for this migration. External configuration-copy scripts must target windows/ for winpython_common.ps1 and winpython_install_para1.ps1.

All Julia scripts and batch callers are byte-identical to the source. Windows launchers now resolve Julia scripts in sibling common/. The shared Julia helper retains portable OS detection for LOAD_PATH separators and reads the optional Kaleido fallback environment setting; the Windows launcher continues to set that setting to 1 as in the supplied source. No native dependency policies or package lists were changed.

Static path checks only; Julia and PowerShell runtimes are unavailable here. Linux/macOS launchers are not implemented.

| Original | Destination | Change |
|---|---|---|
| Julia pkg install_all-ps1.bat | windows/Julia pkg install_all-ps1.bat | Unchanged |
| Julia pkg install_all.jl | common/Julia pkg install_all.jl | Unchanged |
| Julia pkg install_all.ps1 | windows/Julia pkg install_all.ps1 | Path updated |
| Julia_Readme.txt | Julia_Readme.txt | Unchanged |
| README.md | README.md | Unchanged |
| julia_install_logging.ps1 | windows/julia_install_logging.ps1 | Unchanged |
| julia_migrate_packages-ps1.bat | windows/julia_migrate_packages-ps1.bat | Unchanged |
| julia_migrate_packages.jl | common/julia_migrate_packages.jl | Unchanged |
| julia_migrate_packages.ps1 | windows/julia_migrate_packages.ps1 | Path updated |
| julia_pkg_01-essential-ps1.bat | windows/julia_pkg_01-essential-ps1.bat | Unchanged |
| julia_pkg_01-essential.jl | common/julia_pkg_01-essential.jl | Unchanged |
| julia_pkg_01-essential.ps1 | windows/julia_pkg_01-essential.ps1 | Path updated |
| julia_pkg_10-dataformat-ps1.bat | windows/julia_pkg_10-dataformat-ps1.bat | Unchanged |
| julia_pkg_10-dataformat.jl | common/julia_pkg_10-dataformat.jl | Unchanged |
| julia_pkg_10-dataformat.ps1 | windows/julia_pkg_10-dataformat.ps1 | Path updated |
| julia_pkg_20-languages-ps1.bat | windows/julia_pkg_20-languages-ps1.bat | Unchanged |
| julia_pkg_20-languages.jl | common/julia_pkg_20-languages.jl | Unchanged |
| julia_pkg_20-languages.ps1 | windows/julia_pkg_20-languages.ps1 | Path updated |
| julia_pkg_30-plotting-ps1.bat | windows/julia_pkg_30-plotting-ps1.bat | Unchanged |
| julia_pkg_30-plotting.jl | common/julia_pkg_30-plotting.jl | Unchanged |
| julia_pkg_30-plotting.ps1 | windows/julia_pkg_30-plotting.ps1 | Path updated |
| julia_pkg_40-numerical-ps1.bat | windows/julia_pkg_40-numerical-ps1.bat | Unchanged |
| julia_pkg_40-numerical.jl | common/julia_pkg_40-numerical.jl | Unchanged |
| julia_pkg_40-numerical.ps1 | windows/julia_pkg_40-numerical.ps1 | Path updated |
| julia_pkg_50-etc-ps1.bat | windows/julia_pkg_50-etc-ps1.bat | Unchanged |
| julia_pkg_50-etc.jl | common/julia_pkg_50-etc.jl | Unchanged |
| julia_pkg_50-etc.ps1 | windows/julia_pkg_50-etc.ps1 | Path updated |
| julia_pkg_check-ps1.bat | windows/julia_pkg_check-ps1.bat | Unchanged |
| julia_pkg_check.jl | common/julia_pkg_check.jl | Unchanged |
| julia_pkg_check.ps1 | windows/julia_pkg_check.ps1 | Path updated |
| julia_pkg_install_helper.jl | common/julia_pkg_install_helper.jl | Unchanged |
| julia_pkg_precompile-ps1.bat | windows/julia_pkg_precompile-ps1.bat | Unchanged |
| julia_pkg_precompile.jl | common/julia_pkg_precompile.jl | Unchanged |
| julia_pkg_precompile.ps1 | windows/julia_pkg_precompile.ps1 | Path updated |
| julia_pkg_recover-ps1.bat | windows/julia_pkg_recover-ps1.bat | Unchanged |
| julia_pkg_recover.ps1 | windows/julia_pkg_recover.ps1 | Path updated |
| julia_pkg_recovery_verify.jl | common/julia_pkg_recovery_verify.jl | Unchanged |
| julia_pkg_repair-ps1.bat | windows/julia_pkg_repair-ps1.bat | Unchanged |
| julia_pkg_repair.jl | common/julia_pkg_repair.jl | Unchanged |
| julia_pkg_repair.ps1 | windows/julia_pkg_repair.ps1 | Path updated |
| julia_variable_cleanup-ps1.bat | windows/julia_variable_cleanup-ps1.bat | Unchanged |
| julia_variable_cleanup.ps1 | windows/julia_variable_cleanup.ps1 | Unchanged |
| winpython_common.ps1 | windows/winpython_common.ps1 | Unchanged |
| winpython_install_para1.ps1 | windows/winpython_install_para1.ps1 | Unchanged |
