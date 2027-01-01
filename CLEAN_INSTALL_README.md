# Clean installation with integrity gates

Back up configuration and environments outside the depot, preferably to independent storage. Check SSD/RAM before reinstalling. Close Julia/Jupyter. Uninstall Julia, remove the old depot manually, and reinstall Julia. The new launcher never deletes the old depot. Run from elevated PowerShell in windows:

    .\julia_clean_install-ps1.bat

Type INSTALL and select external WinPython when asked. SAFE limits and existing package declarations are preserved. This invokes the existing transaction with --apply once (no separate dry run). Pkg.add may build packages before the gate runs. Each successful add is checked against active manifest tree hashes, with newly seen sources and artifact directories checked once per preflight process. A full registry-backed cache scan occurs at the end of preflight and again after staged runtime tests; a final active-source/artifact and TOML scan follows commit. Generated additions are permitted only for specific paths for Conda, IJulia, RCall, PlotlyJS, PythonCall and WebIO, after comparing original files against a hash-verified pristine archive. Generated contents are not authenticated by that comparison. Unexpected changes or missing references stop installation, rather than becoming dependency skips. Lazy artifacts not downloaded yet cannot be verified.

On failure, preserve the log. Existing manual recovery tools remain available. No automatic deletion or corruption repair is enabled: a repeated integrity failure could indicate storage/RAM issues. To retry after resolving a failure, run .\julia_pkg_transactional_install-ps1.bat --apply; it reuses verified downloads but recomputes the plan and checks, not a persistent group checkpoint. An interrupted transaction lock requires manual review of global TOML and backups before removing it. Existing category launchers are not the recommended clean-install path and do not have the same per-group gates.

After success run the existing external Python configuration/verification and Jupyter kernel registration tools. Full runtime testing on Windows is required. No guarantee against future corruption or sudden restart.
