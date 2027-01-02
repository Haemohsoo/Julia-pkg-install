# Optimized installation (first patch)

Extract over the existing installer root. Option 1 now uses the cumulative transactional engine; option 3 recovers missing packages using the same engine. Existing package declarations and SAFE resource settings are unchanged. No depot deletion. Close Julia/Jupyter before running. Free at least 5 GiB on the depot and temporary drives (10 GiB recommended). The guard is at launch, not continuous.

Preflight exports the resolved environment; the category installation loop is bypassed. Runtime checks import in separate processes with bounded timeouts, and the candidate gets one explicit final strict precompile. Runtime exclusions can trigger one additional planning round by default. A failed critical test, precompile, or round limit aborts without committing candidate TOML files. Downloads and compiled caches can remain. Existing direct versions remain protected; CEnum/Makie conflicts may require a separate reviewed version-change transaction.

Legacy category mode: --legacy-category. Existing --verify-only route remains unchanged. The optimized route does not run all category-specific export/native tests or fallback actions; run separate verification when needed. Kernel registration is not changed.

Static source edit only: Julia/Windows runtime not available here. No speed benchmark.
