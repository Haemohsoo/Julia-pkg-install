using Pkg
function main()
    root = joinpath(first(DEPOT_PATH), "artifacts")
    bad = 0; errors = 0; total = 0
    isdir(root) || (println("[ARTIFACT SCAN] No cache directory"); return 0)
    for name in sort(readdir(root))
        occursin(r"^[0-9a-f]{40}$", name) || continue
        isdir(joinpath(root,name)) || continue
        total += 1
        try
            if Pkg.Artifacts.verify_artifact(Base.SHA1(hex2bytes(name)); honor_overrides=false)
                println("[PASS] ", name)
            else
                bad += 1
                println("[CORRUPTED] ", name)
            end
        catch e
            errors += 1
            println("[ERROR] ", name, " : ", sprint(showerror,e))
        end
        flush(stdout)
    end
    println("[ARTIFACT SCAN] total=",total," corrupted=",bad," errors=",errors)
    return errors > 0 ? 3 : bad > 0 ? 2 : 0
end
exit(main())
