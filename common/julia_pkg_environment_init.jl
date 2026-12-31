# Shared initialization; never write or replace global project/manifest TOML.
using Pkg, TOML
function initialize_global_environment(; registry=true)
    isempty(DEPOT_PATH) && error("No Julia depot configured")
    dir = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
    mkpath(dir)
    projects = filter(f -> f in ("Project.toml", "JuliaProject.toml"), readdir(dir))
    manifests = filter(f -> occursin(r"^(Julia)?Manifest(-v[0-9.]+)?\.toml$", f), readdir(dir))
    isempty(projects) && !isempty(manifests) && error("Manifest exists without project; recover the original project before installation: $dir")
    length(projects) <= 1 || error("Multiple project files; manual review required: $dir")
    for f in vcat(projects, manifests)
        TOML.parsefile(joinpath(dir,f))
    end
    Pkg.activate(dir)
    println(isempty(projects) ? "[INIT] Empty global environment: $dir" : "[PASS] Existing global project: $dir")
    if registry && !any(r -> r.name == "General", Pkg.Registry.reachable_registries())
        println("[INIT] Installing General registry")
        Pkg.Registry.add("General")
    end
    println("[ACTIVE PROJECT] ", Base.active_project())
    return dir
end
