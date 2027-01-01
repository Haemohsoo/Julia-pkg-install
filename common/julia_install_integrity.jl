# Installation integrity gates. Never delete or modify cached package sources.
module InstallIntegrity
using Pkg, SHA, Downloads, TOML, UUIDs
const checked = Set{Tuple{String,String}}()
const artifacts_checked = Set{String}()
struct IntegrityFailure <: Exception
    message::String
end
Base.showerror(io::IO,e::IntegrityFailure) = print(io,"INTEGRITY: ",e.message)
fail(msg) = throw(IntegrityFailure(msg))
tree(path) = Base.SHA1(Pkg.GitTools.tree_hash(path))
function inventory(root)
    result = Dict{String,Any}()
    for (dir, dirs, files) in walkdir(root; follow_symlinks=false)
        for name in vcat(dirs,files)
            p=joinpath(dir,name); rel=replace(relpath(p,root),'\\'=>'/')
            if islink(p)
                result[rel]=(:link,readlink(p))
            elseif isfile(p)
                result[rel]=(:file,open(sha256,p),stat(p).mode & 0o111)
            elseif !isdir(p)
                fail("Unsupported entry $p")
            end
        end
    end
    result
end
function generated(name,rel)
    (name in ("Conda","IJulia","RCall") && rel=="deps/deps.jl") ||
    (name=="PlotlyJS" && rel=="deps/schema.html") ||
    (name=="PythonCall" && occursin(r"(^|/)__pycache__/[^/]+\.cpython-\d+\.pyc$",rel)) ||
    (name=="WebIO" && rel in WEBIO_PATHS)
end
const WEBIO_PATHS = Set(["deps/bundles/" * n * ".bundle.js" for n in ("blink","generic-http","mux","webio")])
function check_source(name,uuid,hash,path; full=false)
    key=(path,string(hash))
    !full && key in checked && return
    isdir(path) || fail("Missing package $name: $path")
    if tree(path)!=hash
        server=get(ENV,"JULIA_PKG_SERVER","https://pkg.julialang.org")
        startswith(server,"https://") || fail("HTTPS reference server required for $name")
        mktempdir() do tmp
            archive=joinpath(tmp,"source.tar.gz"); ref=joinpath(tmp,"ref"); mkpath(ref)
            Downloads.download(rstrip(server,'/') * "/package/$uuid/$hash",archive)
            Pkg.PlatformEngines.unpack(archive,ref)
            tree(ref)==hash || fail("Reference hash mismatch $name")
            a,b=inventory(path),inventory(ref)
            all(k->haskey(a,k) && a[k]==b[k],keys(b)) || fail("Original source missing or changed: $path")
            extras=setdiff(keys(a),keys(b))
            isempty(extras) && fail("Unexplained tree mismatch: $path")
            for rel in extras
                generated(name,rel) && a[rel][1]==:file || fail("Unexpected addition: $path/$rel")
                bytes=read(joinpath(path,rel))
                !isempty(bytes) && !all(iszero,bytes) || fail("Empty or zero-filled generated file: $path/$rel")
            end
            println("[GENERATED ONLY] $name: ",join(sort!(collect(extras)),", "))
        end
    end
    push!(checked,key)
    println("[SOURCE PASS] $name $hash")
end
function artifacts(;full=false)
    root=joinpath(first(DEPOT_PATH),"artifacts")
    isdir(root) || return
    for h in sort(readdir(root))
        occursin(r"^[0-9a-f]{40}$",h) || continue
        !full && h in artifacts_checked && continue
        isdir(joinpath(root,h)) || fail("Invalid artifact directory $h")
        Pkg.Artifacts.verify_artifact(Base.SHA1(hex2bytes(h));honor_overrides=false) || fail("Artifact hash mismatch $h")
        push!(artifacts_checked,h)
        println("[ARTIFACT PASS] $h")
    end
end
function gate(;full=false)
    try
        for (uuid,p) in Pkg.dependencies()
            p.tree_hash === nothing && continue
            p.source === nothing && fail("Missing source path $(p.name)")
            check_source(p.name,uuid,Base.SHA1(hex2bytes(string(p.tree_hash))),p.source;full=full)
        end
        artifacts(;full=full)
        println("[INTEGRITY PASS] active package sources and cached artifacts; full=$full")
        flush(stdout)
    catch e
        e isa InterruptException && rethrow()
        e isa IntegrityFailure && rethrow()
        fail(sprint(showerror,e))
    end
end
# Full registry-backed scan includes unused package versions from failed trials.
function full_cache()
    empty!(checked); empty!(artifacts_checked)
    gate(;full=true)
    root=joinpath(first(DEPOT_PATH),"packages")
    isdir(root) || return
    names=Set(readdir(root)); refs=Dict{Tuple{String,String},Set{Tuple{UUID,Base.SHA1}}}()
    for reg in Pkg.Registry.reachable_registries(), (uuid,entry) in reg.pkgs
        entry.name in names || continue
        info=applicable(Pkg.Registry.registry_info,reg,entry) ? Pkg.Registry.registry_info(reg,entry) : Pkg.Registry.registry_info(entry)
        for v in values(info.version_info), n in (4,5)
            h=v.git_tree_sha1; slug=Base.version_slug(uuid,h,n)
            isdir(joinpath(root,entry.name,slug)) || continue
            push!(get!(refs,(entry.name,slug),Set{Tuple{UUID,Base.SHA1}}()),(uuid,h))
        end
    end
    for name in sort(readdir(root))
        isdir(joinpath(root,name)) || continue
        for slug in sort(readdir(joinpath(root,name)))
            path=joinpath(root,name,slug); isdir(path) || continue
            r=get(refs,(name,slug),Set{Tuple{UUID,Base.SHA1}}())
            length(r)==1 || fail("No unique registry reference: $path")
            uuid,h=only(r)
            check_source(name,uuid,h,path)
        end
    end
    println("[FULL CACHE PASS]")
end
end
