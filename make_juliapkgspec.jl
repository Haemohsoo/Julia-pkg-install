# Portable backup of the global Julia environment; no package updates.
using Dates, TOML, SHA
println("[START] Backup"); flush(stdout)
source = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
root = isempty(ARGS) ? @__DIR__ : abspath(ARGS[1])
files = ("Project.toml", "Manifest.toml")
for f in files
    isfile(joinpath(source,f)) || error("Missing $f in $source")
    TOML.parsefile(joinpath(source,f))
end
isempty(get(TOML.parsefile(joinpath(source,files[1])), "deps", Dict())) && error("Refusing to back up an empty project")
for f in readdir(source)
    occursin(r"^(JuliaProject|JuliaManifest|Manifest-v|JuliaManifest-v)", f) && error("Alternative environment file requires manual review: $f")
end
mkpath(root)
dest = joinpath(root, "make_juliapkgspec_$(VERSION)_" * Dates.format(now(), "yymmddHHMMSS"))
mkdir(dest)
for f in files
    cp(joinpath(source,f), joinpath(dest,f))
    println("[SHA256] ", f, " ", bytes2hex(sha256(read(joinpath(dest,f)))))
end
println("[PASS] Backup: ", dest)
