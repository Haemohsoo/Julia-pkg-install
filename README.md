# Julia-pkg-install
## Native integration (Step 5J)
CxxWrap, Clang and CEnum are conditional targets with PRESERVE_ALL for their own installation. CBinding remains commented out (Windows layout failures). Existing CBinding is not removed. Use transactional installer dry run first. After installation, run windows/julia_pkg_native_verify-ps1.bat as administrator; it detects existing UCRT64 and dedicated vcpkg CMake/Ninja from configured roots. No tool installation. The native verification uses a temporary copy of Clang tests and requires direct CEnum.


## Parallel computing (Step 6J)

The numerical category includes Polyester, OhMyThreads, ThreadsX, FLoops, Folds, FoldsThreads, Transducers, ThreadPools, LoopVectorization, Hwloc, MPI, MPIPreferences. New installations of these packages and optional Dagger use PRESERVE_ALL; existing registrations are reused. KernelAbstractions is a required preflight priority, and Dagger is attempted last in preflight and skipped on conflicts. No new version pins or MPI backend changes are introduced. Use the existing dependency preflight and transactional dry run before applying. Transaction smoke checks import registered parallel packages; they do not repeat the full numerical or multi-rank benchmarks. Existing thread utilities and backup scripts are unchanged.

## Fresh environment initialization (2026-12-31)
The shared initializer creates the version-specific global environment directory, activates it, checks existing TOML syntax and installs General only if absent. Empty projects are valid: no placeholder global Project.toml or Manifest.toml is written. Preflight and transaction dry runs may create directories and download registry/package data, but preserve the original global project/manifest file set (including an empty set). Manifest without project or multiple project files requires manual review. Existing package declarations and conflict priorities are unchanged. Close other Julia package managers before running. Windows runtime testing is pending.
