using Pkg, UUIDs, Downloads, SHA, Tar

function inventory(root)
    files = Dict{String,Tuple{String,Int,String}}()
    for (dir, dirs, names) in walkdir(root; follow_symlinks=false)
        for name in vcat(dirs, names)
            p = joinpath(dir, name)
            rel = replace(relpath(p, root), '\\' => '/')
            if islink(p)
                files[rel] = ("link", 0, readlink(p))
            elseif isfile(p)
                files[rel] = ("file", filesize(p), open(io -> bytes2hex(sha256(io)), p))
            elseif !isdir(p)
                error("Unsupported file type: $p")
            end
        end
    end
    files
end
function zero_filled(p)
    filesize(p) > 0 || return false
    open(p) do io
        while !eof(io)
            all(iszero, read(io, 1024*1024)) || return false
        end
        true
    end
end
function main()
    length(ARGS) in (1,2) || error("Expected report directory and optional --strict")
    strict = length(ARGS) == 2
    strict && ARGS[2] != "--strict" && error("Unknown option")
    report = abspath(ARGS[1])
    ispath(report) && error("Report directory already exists")
    for depot in DEPOT_PATH
        d = normpath(abspath(depot))
        r = normpath(report)
        if Sys.iswindows(); d = lowercase(d); r = lowercase(r); end
        (r == d || startswith(r, rstrip(d, ['/', '\\']) * (Sys.iswindows() ? "\\" : "/"))) && error("Report must be outside depot")
    end
    mkpath(report)
    server = get(ENV, "JULIA_PKG_SERVER", "https://pkg.julialang.org")
    isempty(server) && error("JULIA_PKG_SERVER is disabled; reference download requires a package server")
    startswith(server, "https://") || error("HTTPS package server required")
    root = joinpath(first(DEPOT_PATH), "packages")
    isdir(root) || error("Missing package cache: $root")
    names = Set(readdir(root))
    refs = Dict{Tuple{String,String},Set{Tuple{UUID,Base.SHA1}}}()
    regs = Pkg.Registry.reachable_registries()
    isempty(regs) && error("No reachable registry; cannot verify package trees")
    for reg in regs, (uuid, entry) in reg.pkgs
        entry.name in names || continue
        info = if applicable(Pkg.Registry.registry_info, reg, entry)
            Pkg.Registry.registry_info(reg, entry)
        else
            Pkg.Registry.registry_info(entry)
        end
        for (_, version) in info.version_info
            hash = version.git_tree_sha1
            for n in (4, 5)
                slug = Base.version_slug(uuid, hash, n)
                isdir(joinpath(root, entry.name, slug)) || continue
                push!(get!(refs, (entry.name, slug), Set{Tuple{UUID,Base.SHA1}}()), (uuid, hash))
            end
        end
    end
    compared = errors = unknown = matched = generated = suspicious = 0
    open(joinpath(report, "comparison.tsv"), "w") do out
        println(out, "package\tslug\tstatus\tpath\tlocal_sha256_or_target\treference_sha256_or_target")
        for name in sort(readdir(root))
            isdir(joinpath(root,name)) || continue
            for slug in sort(readdir(joinpath(root,name)))
            path = joinpath(root,name,slug)
            isdir(path) || continue
            try
                expected = get(refs, (name,slug), Set{Tuple{UUID,Base.SHA1}}())
                if length(expected) != 1
                    unknown += 1
                    println("[UNVERIFIED] $name/$slug")
                    continue
                end
                uuid, hash = only(expected)
                if Base.SHA1(Pkg.GitTools.tree_hash(path)) == hash
                    matched += 1
                    continue
                end
                println("[COMPARE] $name/$slug expected=$hash")
                mktempdir(report) do tmp
                    archive = joinpath(tmp,"package.tar.gz")
                    reference = joinpath(tmp,"reference")
                    Downloads.download(rstrip(server, '/') * "/package/$uuid/$hash", archive)
                    mkpath(reference)
                    # Pkg's bundled unpacker supports package-server gzip archives.
                    Pkg.PlatformEngines.unpack(archive, reference)
                    Base.SHA1(Pkg.GitTools.tree_hash(reference)) == hash || error("Reference tree hash mismatch")
                    a,b = inventory(path),inventory(reference)
                    differences = 0
                    allowed = true
                    for rel in sort!(collect(union(keys(a),keys(b))))
                        x,y = get(a,rel,nothing),get(b,rel,nothing)
                        x == y && continue
                        differences += 1
                        status = x === nothing ? "MISSING" : y === nothing ? "ADDED" : "MODIFIED"
                        if x !== nothing && x[1] == "file" && zero_filled(joinpath(path,rel))
                            status *= "_ZERO_FILLED"
                        end
                        # Only known generated paths in the six reviewed versions.
                        known = ((name,slug) in (("Conda","ZsL7V"),("IJulia","AMfj3"),("RCall","LtjXb")) && rel == "deps/deps.jl") ||
                            ((name,slug)==("PlotlyJS","Tl0he") && rel=="deps/schema.html") ||
                            ((name,slug)==("PythonCall","cwH4g") && occursin(r"(^|/)__pycache__/[^/]+\.cpython-314\.pyc$",rel))
                        allowed &= status == "ADDED" && known && x !== nothing && x[1] == "file"
                        println(out, join((name,slug,status,repr(rel),x === nothing ? "" : repr(x[3]),y === nothing ? "" : repr(y[3])), '\t'))
                        println("[$status] $name/$slug/",repr(rel))
                    end
                    if differences > 0 && allowed
                        generated += 1
                        println("[GENERATED_ONLY] $name/$slug")
                    else
                        suspicious += 1
                        println("[REVIEW_REQUIRED] $name/$slug")
                    end
                    flush(out)
                end
                compared += 1
            catch e
                errors += 1
                println("[ERROR] $name/$slug : ",sprint(showerror,e))
            end
            flush(stdout)
            end
        end
    end
    println("[COMPARISON] matched=$matched compared=$compared unverified=$unknown errors=$errors")
    println("[SOURCE VERIFICATION] exact=$matched generated_only=$generated review_required=$suspicious unverified=$unknown errors=$errors")
    println("[REPORT] $report")
    errors > 0 ? 3 : unknown > 0 ? 4 : strict && suspicious > 0 ? 2 : 0
end
exit(main())
