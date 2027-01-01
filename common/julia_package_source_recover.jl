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

# Explicit recovery scope from the reviewed comparison; never expand automatically.
const TARGETS = [
    ("ContextVariablesX", "ujYRr", "25cc3803f1030ab855e383129dcd3dc294e322cc"),
    ("FLoopsBase", "Ix3bo", "656f7a6859be8673bf1f35da5670246b923964f7"),
    ("PrettyPrint", "z2Fty", "632eb4abab3449ab30c5e1afaa874f0b98b586e4"),
    ("TaskLocalValues", "KoeHh", "67e469338d9ce74fc578f7db1736a74d93a49eb8"),
    ("ThreadedScans", "ST6hu", "ca1ba3000289eacba571aaa4efcefb642e7a1de6")]
tree(p) = Base.SHA1(Pkg.GitTools.tree_hash(p))
function reference_uuid(name, slug, hash)
    ids = Set{UUID}()
    for reg in Pkg.Registry.reachable_registries(), (uuid, entry) in reg.pkgs
        entry.name == name || continue
        info = applicable(Pkg.Registry.registry_info, reg, entry) ? Pkg.Registry.registry_info(reg, entry) : Pkg.Registry.registry_info(entry)
        any(v -> v.git_tree_sha1 == hash, values(info.version_info)) || continue
        Base.version_slug(uuid, hash, length(slug)) == slug && push!(ids, uuid)
    end
    length(ids) == 1 || error("No unique registry reference: $name/$slug")
    only(ids)
end
function check_plain(p)
    islink(p) && error("Link requires manual review: $p")
    for (dir, dirs, files) in walkdir(p; follow_symlinks=false)
        for n in vcat(dirs, files)
            islink(joinpath(dir,n)) && error("Link requires manual review: $(joinpath(dir,n))")
        end
    end
end
function main()
    length(ARGS)==2 || error("Expected mode and backup directory")
    mode, backup = ARGS
    mode in ("repair", "restore") || error("Invalid mode")
    backup = abspath(backup)
    depot = abspath(first(DEPOT_PATH))
    b,d = lowercase(normpath(backup)),lowercase(normpath(depot))
    (b==d || startswith(b, d * (Sys.iswindows() ? "\\" : "/"))) && error("Backup must be outside depot")
    ispath(backup) && error("Backup already exists")
    mkpath(backup)
    server = get(ENV,"JULIA_PKG_SERVER","https://pkg.julialang.org")
    startswith(server,"https://") || error("HTTPS package server required")
    root = joinpath(depot,"packages")
    open(joinpath(backup,"recovery.tsv"),"w") do log
        println(log,"package\tslug\tstatus\texpected")
        for (name,slug,hex) in TARGETS
            hash = Base.SHA1(hex2bytes(hex))
            uuid = reference_uuid(name,slug,hash)
            src = joinpath(root,name,slug)
            if isdir(src) && tree(src)==hash
                println("[PASS_ALREADY] $name/$slug"); continue
            end
            if mode=="restore" && ispath(src)
                error("Restore refuses to overwrite existing $src")
            end
            if mode=="repair" && !isdir(src)
                error("Missing $src; use restore mode")
            end
            mktempdir(backup) do tmp
                archive=joinpath(tmp,"package.tar.gz")
                ref=joinpath(tmp,"reference"); mkpath(ref)
                Downloads.download(rstrip(server,'/') * "/package/$uuid/$hash",archive)
                Pkg.PlatformEngines.unpack(archive,ref)
                tree(ref)==hash || error("Reference hash mismatch: $name")
                check_plain(ref)
                if mode=="repair"
                    check_plain(src)
                    a,b=inventory(src),inventory(ref)
                    damaged=[r for r in keys(b) if haskey(a,r) && a[r]!=b[r] && a[r][1]=="file" && b[r][1]=="file" && zero_filled(joinpath(src,r))]
                    isempty(damaged) && error("No confirmed zero-filled original: $name")
                    # Refuse unexpected changes; preserve locally generated files for review.
                    all(r -> haskey(a,r) && (a[r]==b[r] || r in damaged), keys(b)) || error("Other original changes: $name")
                    isempty(setdiff(keys(a),keys(b))) || error("Additional files require review: $name")
                    target=joinpath(backup,name,slug); mkpath(dirname(target))
                    cp(src,target)
                    inventory(target)==a && inventory(src)==a || error("Backup verification failed: $name")
                    println(log,"$name\t$slug\tVerifiedBackup\t$hash"); flush(log)
                end
                mkpath(dirname(src))
                # Stage on the destination volume; verify before switching directories.
                mktempdir(dirname(src)) do stage
                    clean = joinpath(stage, "clean")
                    mkpath(clean)

                    # Extract directly onto the destination volume.
                    Pkg.PlatformEngines.unpack(archive, clean)

                    reference_hash = tree(ref)
                    staged_hash = tree(clean)

                    println("[PACKAGE] $name/$slug")
                    println("[HASH] Expected  : ", hash)
                    println("[HASH] Reference : ", reference_hash)
                    println("[HASH] Staged    : ", staged_hash)

                    if staged_hash != hash
                        a = inventory(ref)
                        b = inventory(clean)

                        for r in sort(collect(union(keys(a), keys(b))))
                            if !haskey(a, r)
                                println("[ADDED] ", r)
                            elseif !haskey(b, r)
                                println("[MISSING] ", r)
                            elseif a[r] != b[r]
                                println("[MODIFIED] ", r)
                                println("  Reference: ", a[r])
                                println("  Staged:    ", b[r])
                            end
                        end

                        error("Staged tree hash mismatch: $name/$slug")
                    end

                    println("[PASS] Staged tree verified")
                    old=joinpath(stage,"old")
                    if mode=="repair"
                        inventory(src)==inventory(joinpath(backup,name,slug)) || error("Source changed during repair")
                        mv(src,old)
                    end
                    try
                        mv(clean,src)
                        tree(src)==hash || error("Installed tree hash mismatch")
                    catch
                        if isdir(old)
                            ispath(src) && mv(src,joinpath(stage,"failed"))
                            mv(old,src)
                        end
                        rethrow()
                    end
                end
                println(log,"$name\t$slug\tRestored\t$hash"); flush(log)
                println("[RESTORED] $name/$slug $hash")
            end
        end
    end
    println("[PASS] Recovery complete. Backup: $backup")
end
main()
