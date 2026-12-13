# Read-only inspection: no Pkg activation, registry access or precompilation.
println("[START] Julia environment inspection"); flush(stdout)
using TOML
project = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
println("[DEPOT] ", DEPOT_PATH)
println("[PROJECT] ", project)
function first_existing(names)
    for name in names
        path = joinpath(project, name)
        isfile(path) && return path
    end
    return ""
end
series = "$(VERSION.major).$(VERSION.minor)"
p = first_existing(("JuliaProject.toml", "Project.toml"))
m = first_existing(("JuliaManifest-v$series.toml", "Manifest-v$series.toml", "JuliaManifest.toml", "Manifest.toml"))
if !isfile(p) || !isfile(m)
    println("[FAIL] Project or Manifest missing")
    exit(1)
end
deps = get(TOML.parsefile(p), "deps", Dict())
manifest = TOML.parsefile(m)
println("[DIRECT DEPENDENCIES] ", length(deps))
println("[MANIFEST JULIA VERSION] ", get(manifest, "julia_version", "unknown"))
println("[MANIFEST PACKAGE NAMES] ", length(get(manifest, "deps", Dict())))
for folder in ("packages", "artifacts", "registries")
    path = joinpath(first(DEPOT_PATH), folder)
    println("[DIRECTORY] ", path, " : ", isdir(path) ? "present" : "missing")
end
for name in sort!(collect(keys(deps)))
    println("[REGISTERED] ", name)
end
required = ("IJulia", "Plots", "PlotlyJS", "RCall")
missing = filter(n -> !haskey(deps, n), required)
println("[MISSING EXPECTED] ", join(missing, ", "))
records = get(manifest, "deps", Dict())
consistent = true
for (name, uuid) in deps
    entries = get(records, name, [])
    entries = entries isa AbstractVector ? entries : [entries]
    if !any(e -> e isa AbstractDict && get(e, "uuid", nothing) == uuid, entries)
        println("[FAIL] Missing or mismatched manifest UUID: ", name)
        consistent = false
    end
end
ok = consistent && !isempty(deps) && isempty(missing) && isdir(joinpath(first(DEPOT_PATH), "packages"))
println(ok ? "[PASS] Metadata check (imports not tested)" : "[FAIL] Environment incomplete")
exit(ok ? 0 : 1)
