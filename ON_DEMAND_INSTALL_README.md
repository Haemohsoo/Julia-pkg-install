# On-demand installation

Extract this patch over the existing installer root. No package declarations are removed.

- Existing menu options 1–3 retain FULL package selection by default.
- Option 4 requests all existing candidates except the optional groups in `common/julia_pkg_install_policy.jl`. It does not uninstall existing packages. Use on a fresh depot for initial disk savings, or on an existing depot to avoid adding deferred packages.
- Option 5 or `julia_pkg_install_on_demand-ps1.bat native` requests optional groups or individual existing candidate names. SAFE resources and no indirect downgrades are requested. Existing direct versions remain protected. Conditional skips must be reviewed in logs.
- `julia_pkg_artifact_audit-ps1.bat` reports installed artifact sizes and active-manifest declarations; unmapped does not mean unused. It does not delete or download artifacts.
- Native Pkg lazy behavior and full cached-artifact integrity checks are unchanged. No forced-lazy modifications or external DLL substitutions. Precompile and runtime verification retain existing ESSENTIAL defaults; optional imports are deferred unless FULL verification is explicitly selected.
- Dependency resolution can still pull in deferred packages indirectly, and failed trials can leave cached downloads. Savings are not guaranteed. Existing installations will not shrink from applying this patch.
- GPU group includes Dagger because existing preflight requires KernelAbstractions for Dagger. MPI group includes MPIPreferences. These are proposed grouping decisions. Numerical packages outside these groups remain candidates.
- No Windows/Julia execution test was available when preparing this patch. Test on Windows and review logs before any clean reinstall.
