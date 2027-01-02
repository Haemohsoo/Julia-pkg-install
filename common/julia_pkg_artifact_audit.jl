using Pkg, TOML, Printf
root = joinpath(first(DEPOT_PATH), "artifacts")
rows = Dict{String,Set{Tuple{String,String,Bool}}}()
for p in values(Pkg.dependencies())
    p.source === nothing && continue
    for filename in ("Artifacts.toml","JuliaArtifacts.toml")
        path = joinpath(p.source,filename)
        isfile(path) || continue
        for (name,value) in TOML.parsefile(path)
            for entry in (value isa Vector ? value : [value])
                entry isa AbstractDict || continue
                hash = get(entry,"git-tree-sha1","")
                occursin(r"^[0-9a-f]{40}$",hash) || continue
                isdir(joinpath(root,hash)) || continue
                push!(get!(rows,hash,Set{Tuple{String,String,Bool}}()),(p.name,name,get(entry,"lazy",false)))
            end
        end
    end
end
sizes = Dict{String,Float64}()
if isdir(root)
    for hash in readdir(root)
        occursin(r"^[0-9a-f]{40}$",hash) || continue
        path = joinpath(root,hash)
        isdir(path) || continue
        sizes[hash] = sum((filesize(joinpath(d,f)) for (d,_,fs) in walkdir(path) for f in fs if !islink(joinpath(d,f)));init=0)/1024^2
    end
end
for hash in sort!(collect(keys(sizes));by=h->sizes[h],rev=true)
    owners = get(rows,hash,Set{Tuple{String,String,Bool}}())
    label = isempty(owners) ? "UNMAPPED (not proof of unused)" : join(["$p:$a lazy=$l" for (p,a,l) in sort!(collect(owners))],"; ")
    @printf("%10.2f MiB  %s  %s\n",sizes[hash],hash,label)
end
@printf("Total: %.2f MiB\n",sum(values(sizes);init=0.0))
@printf("Mapped lazy-only: %.2f MiB\n",sum((sizes[h] for (h,owners) in rows if all(x->x[3],owners));init=0.0))
println("[AUDIT COMPLETE] No artifact downloads or deletions requested.")
