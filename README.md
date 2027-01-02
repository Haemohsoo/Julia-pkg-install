# Julia-pkg-install
## Native integration (Step 5J)
CxxWrap, Clang and CEnum are conditional targets with PRESERVE_ALL for their own installation. CBinding remains commented out (Windows layout failures). Existing CBinding is not removed. Use transactional installer dry run first. After installation, run windows/julia_pkg_native_verify-ps1.bat as administrator; it detects existing UCRT64 and dedicated vcpkg CMake/Ninja from configured roots. No tool installation. The native verification uses a temporary copy of Clang tests and requires direct CEnum.


## Parallel computing (Step 6J)

The numerical category includes Polyester, OhMyThreads, ThreadsX, FLoops, Folds, FoldsThreads, Transducers, ThreadPools, LoopVectorization, Hwloc, MPI, MPIPreferences. New installations of these packages and optional Dagger use PRESERVE_ALL; existing registrations are reused. KernelAbstractions is a required preflight priority, and Dagger is attempted last in preflight and skipped on conflicts. No new version pins or MPI backend changes are introduced. Use the existing dependency preflight and transactional dry run before applying. Transaction smoke checks import registered parallel packages; they do not repeat the full numerical or multi-rank benchmarks. Existing thread utilities and backup scripts are unchanged.

## Fresh environment initialization (2026-12-31)
The shared initializer creates the version-specific global environment directory, activates it, checks existing TOML syntax and installs General only if absent. Empty projects are valid: no placeholder global Project.toml or Manifest.toml is written. Preflight and transaction dry runs may create directories and download registry/package data, but preserve the original global project/manifest file set (including an empty set). Manifest without project or multiple project files requires manual review. Existing package declarations and conflict priorities are unchanged. Close other Julia package managers before running. Windows runtime testing is pending.

## Windows SAFE mode (2027-01-01)
Windows package launchers default to SAFE: 2 Julia threads, 1 GC thread, 1 precompile task, 2 package downloads, BLAS/OMP/MKL limits of 1, and preflight groups of at most 5. Set JULIA_INSTALL_MODE=FULL in the launching shell to opt out. No persistent kernel or Windows settings are changed. Resource snapshots are logged before Python validation and after Julia exits; these are not continuous monitoring or hard memory limits. Existing transaction backup/recovery behavior is unchanged. See SAFE_INSTALL_README.md.

## Depot integrity recovery (2027-01-01)
See [DEPOT_RECOVERY_README.md](DEPOT_RECOVERY_README.md). Preflight and transaction now check cached TOML before resolving.

## Clean installation
See [CLEAN_INSTALL_README.md](CLEAN_INSTALL_README.md) for the new SAFE clean-install launcher and incremental integrity gates.

## Optional package installation
See [ON_DEMAND_INSTALL_README.md](ON_DEMAND_INSTALL_README.md) for package selection and artifact audit.
