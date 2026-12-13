# Portable restore. Instantiate the recorded manifest without Pkg.update.
using TOML, Dates, SHA
println("[START] Restore validation"); flush(stdout)
length(ARGS) == 1 || error("Usage: restore_juliapkgspec.jl BACKUP_DIRECTORY")
source = abspath(ARGS[1])
files = ("Project.toml", "Manifest.toml")
for f in files
    isfile(joinpath(source,f)) || error("Missing backup file: $f")
end
p = TOML.parsefile(joinpath(source,files[1]))
m = TOML.parsefile(joinpath(source,files[2]))
get(m,"julia_version", "") == string(VERSION) || error("Backup Julia version differs from runtime")
deps = get(p,"deps",Dict())
isempty(deps) && error("Backup project is empty")
entries = get(m,"deps",Dict())
for (name, uuid) in deps
    any(e -> get(e,"uuid",nothing) == uuid, get(entries,name,[])) || error("Manifest missing direct dependency: $name")
end
for (name, group) in entries, e in group
    haskey(e,"path") && error("Local path dependency requires manual review: $name")
end
target = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
realpath(source) == (isdir(target) ? realpath(target) : abspath(target)) && error("Backup and destination must differ")
if isdir(target)
    for f in readdir(target)
        occursin(r"^(JuliaProject|JuliaManifest|Manifest-v|JuliaManifest-v)", f) && error("Alternative environment file requires manual review: $f")
    end
end
println("[SOURCE] ", source, "\n[TARGET] ", target, "\n[DIRECT] ", length(deps)); flush(stdout)
ENV["JULIA_PKG_PRECOMPILE_AUTO"] = "0"
ENV["IJULIA_NODEFAULTKERNEL"] = "1"
using Pkg
mkpath(target)
# Stage alongside the target so the original environment remains intact until success.
mktempdir(dirname(target); prefix="restore-stage-") do stage
    for f in files
        cp(joinpath(source,f), joinpath(stage,f))
    end
    println("[INSTANTIATE] Downloading recorded packages and artifacts"); flush(stdout)
    Pkg.activate(stage)
    Pkg.instantiate(; allow_autoprecomp=false)
    for f in files
        sha256(read(joinpath(stage,f))) == sha256(read(joinpath(source,f))) || error("Instantiation changed $f; refusing to commit")
    end
    saved = mktempdir(target; prefix="before-restore-", cleanup=false)
    for f in files
        isfile(joinpath(target,f)) && cp(joinpath(target,f),joinpath(saved,f))
    end
    println("[PREVIOUS ENVIRONMENT] ", saved)
    try
        for f in files
            cp(joinpath(stage,f),joinpath(target,f); force=true)
        end
    catch
        for f in files
            old = joinpath(saved,f)
            isfile(old) ? cp(old,joinpath(target,f);force=true) : rm(joinpath(target,f);force=true)
        end
        rethrow()
    end
    Pkg.activate(target)
    println("[PASS] Recorded environment restored. Run separate precompile and import checks.")
end
