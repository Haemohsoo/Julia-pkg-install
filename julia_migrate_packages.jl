# Platform-independent migration between Julia global environments.
using Pkg, Dates, TOML
length(ARGS) == 2 || error("Usage: julia julia_migrate_packages.jl SOURCE TARGET")
source, target = abspath.(ARGS)
expected = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
normpath(target) == normpath(expected) || error("Target must be the current Julia global environment")
isdir(source) || error("Source directory missing")
project = joinpath(source, "Project.toml")
isfile(project) || error("Source Project.toml missing")
realpath(source) == realpath(dirname(target)) && error("Invalid source")
source == target && error("Source and target must differ")
ispath(target) && realpath(source) == realpath(target) && error("Source and target must differ")
metadata = TOML.parsefile(project)
isempty(get(metadata, "deps", Dict())) && error("Source project has no dependencies")
stamp = Dates.format(now(), "yyyymmdd-HHMMSS-sss")
backup = target * ".backup-" * stamp
failed = target * ".failed-" * stamp
ispath(backup) && error("Backup already exists")
ispath(failed) && error("Failed environment path already exists")
ENV["JULIA_PKG_PRECOMPILE_AUTO"] = "0"
had_target = ispath(target)
if had_target
    mv(target, backup)
    println("[BACKUP] ", backup)
end
function step(f, name)
    println("[STEP] ", name); flush(stdout)
    f()
end
try
    mkpath(target)
    cp(project, joinpath(target, "Project.toml"))
    Pkg.activate(target)
    step(() -> Pkg.Registry.update(), "Registry update")
    step(() -> Pkg.resolve(), "Resolve dependencies")
    step(() -> Pkg.instantiate(), "Instantiate packages")
    step(() -> Pkg.update(), "Update packages")
    if haskey(Pkg.project().dependencies, "IJulia")
        step(() -> Pkg.build("IJulia"), "Rebuild IJulia")
    end
    step(() -> Pkg.precompile(), "Precompile packages")
    step(() -> Pkg.status(), "Package status")
    println(DEPOT_PATH); println(Base.active_project())
    println("[SUCCESS] Migration completed")
catch
    if ispath(target)
        mv(target, failed)
        println(stderr, "[FAILED ENVIRONMENT] ", failed)
    end
    if had_target
        mv(backup, target)
        println(stderr, "[RESTORED] ", target)
    end
    rethrow()
end
