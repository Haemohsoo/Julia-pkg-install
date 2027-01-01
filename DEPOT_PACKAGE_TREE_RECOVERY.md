# Package source tree integrity — first validation stage

Run from windows: `julia_depot_repair-ps1.bat -PackageTrees`.
This is read-only, sequential, and uses the selected Julia depot's reachable registry metadata.
The scanner uses registry UUID and tree hash to derive cache slugs (4 and 5 characters), then compares the full Git tree hash. It does not trust cached Project.toml for identity.
Unregistered, historical, or ambiguous entries may be UNVERIFIED. Registry integrity itself is not established by this scan. Windows symlink or mode differences and locally modified packages can cause mismatches; review before removal.
Exit codes: 0 all verified; 2 mismatches; 3 scan errors; 4 unverified entries without mismatches/errors. An initialization exception may exit 1.
No automatic quarantine or preflight gate is enabled for this new scan until Windows runtime validation. Existing TOML and artifact checks and repair remain unchanged. Do not use -Repair with -PackageTrees.
Julia Pkg internal registry and GitTools APIs are version-dependent; runtime testing is required.
