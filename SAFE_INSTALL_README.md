# Windows SAFE installation — 2027-01-01

Close other Julia and Jupyter processes. Use an elevated PowerShell.

1. Run `julia_configure_external_python-ps1.bat` only if PythonCall and PythonPlot are already installed; this verifies the bridge before persisting settings. Otherwise install packages first.
2. Run `julia_pkg_dependency_preflight-ps1.bat` and inspect the log.
3. Run `julia_pkg_transactional_install-ps1.bat` without arguments for a dry run. Only after success, repeat with `--apply`.

SAFE is default. FULL opts out of the new limits, not the existing transactional protections. Child Julia processes inherit environment limits. Package grouping changes resolver trial order within existing priority tiers and may change the compatible subset. No packages are deleted. Existing transaction lock and backup behavior remains unchanged; do not remove a stale lock until checking project/manifest integrity and ensuring no installer is running.

Resource snapshots are advisory, not continuous monitoring. No automatic reboot recovery, hard memory cap, new retry mechanism or crash diagnosis is implemented. The existing verification timeout is unchanged. Windows and Julia execution testing is required. The external Python validation now captures the native exit code immediately and tolerates stderr output under Windows PowerShell. No Conda cache cleanup is performed.
