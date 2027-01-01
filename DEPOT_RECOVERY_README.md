# Depot recovery (2027-01-01)
Close all Julia sessions and package managers. Run from windows in PowerShell 5.1:

```powershell
.\julia_depot_repair-ps1.bat
.\julia_depot_repair-ps1.bat -Repair
.\julia_pkg_dependency_preflight-ps1.bat
.\julia_depot_repair-ps1.bat
```

The first command scans only. Repair requires typing QUARANTINE; it copies affected package-version directories to F:\Julia-depot-quarantine, verifies file SHA256 hashes, records recovery.csv and removes only the backed-up cache version. Keep the backup; it contains corrupt data and should not normally be restored. To restore for investigation, close Julia and copy the recorded Backup to Original only if Original does not exist. Do not overwrite clean downloads. A failed operation can leave a partial quarantine; inspect the manifest and paths before retrying.

Preflight and transactional launchers now block on invalid cached TOML (including syntax errors). The repair utility automatically handles null bytes only; other parse errors require manual review. Empty TOML is valid. No artifact or package tree registry hash verification is implemented. No package lists or conflict policies changed. No Windows runtime test was available when preparing this patch. Do not proceed to transaction until preflight succeeds.
