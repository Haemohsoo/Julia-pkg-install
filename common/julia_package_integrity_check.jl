using Pkg, TOML, UUIDs

# Registry metadata is the reference, never the cached Project.toml.
function main()
    root = joinpath(first(DEPOT_PATH), "packages")
    isdir(root) || error("Missing package cache: $root")
    names = Set(readdir(root))
    refs = Dict{Tuple{String,String},Set{Base.SHA1}}()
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
                push!(get!(refs, (entry.name, slug), Set{Base.SHA1}()), hash)
            end
        end
    end
    total = passed = bad = unknown = errors = 0
    for name in sort(readdir(root))
        parent = joinpath(root, name)
        isdir(parent) || continue
        for slug in sort(readdir(parent))
            path = joinpath(parent, slug)
            isdir(path) || continue
            total += 1
            try
                expected = get(refs, (name, slug), Set{Base.SHA1}())
                if length(expected) != 1
                    unknown += 1
                    println("[UNVERIFIED] ", name, "/", slug, " references=", length(expected))
                else
                    actual = Base.SHA1(Pkg.GitTools.tree_hash(path))
                    if actual == only(expected)
                        passed += 1
                        println("[PASS] ", name, "/", slug)
                    else
                        bad += 1
                        println("[TREE_MISMATCH] ", name, "/", slug)
                        println("[HASH] expected=", only(expected), " actual=", actual)
                    end
                end
            catch e
                errors += 1
                println("[ERROR] ", name, "/", slug, " : ", sprint(showerror, e))
            end
            flush(stdout)
        end
    end
    println("[PACKAGE TREE SCAN] total=",total," passed=",passed," mismatched=",bad," unverified=",unknown," errors=",errors)
    return errors > 0 ? 3 : bad > 0 ? 2 : unknown > 0 ? 4 : 0
end
exit(main())
