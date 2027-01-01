using Pkg, TOML, SHA, Dates
include(joinpath(@__DIR__, "julia_pkg_environment_init.jl"))
include(joinpath(@__DIR__, "julia_install_integrity.jl"))
const GLOBAL = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
const PREFS = ("LocalPreferences.toml", "JuliaLocalPreferences.toml")
files(dir) = sort(filter(f -> occursin(r"^(Julia)?(Project|Manifest)(-v[0-9.]+)?\.toml$", f), (isdir(dir) ? readdir(dir) : String[])))
snapshot(dir) = Dict(f=>bytes2hex(sha256(read(joinpath(dir,f)))) for f in files(dir))
prefs(dir) = Dict(f=>bytes2hex(sha256(read(joinpath(dir,f)))) for f in PREFS if isfile(joinpath(dir,f)))
function child(project, script, args...)
    cmd = `$(Base.julia_cmd()) --startup-file=no --history-file=no --project=$project --color=no $script $args`
    run(addenv(cmd,"JULIA_LOAD_PATH"=> (Sys.iswindows() ? "@;@stdlib" : "@:@stdlib"), "JULIA_PKG_PRECOMPILE_AUTO"=>"0", "IJULIA_NODEFAULTKERNEL"=>"1", "MPLBACKEND"=>"Agg"))
end
function verify(project, names)
    for name in names
        occursin(r"^[A-Za-z][A-Za-z0-9_]*$",name) || error("Invalid package name")
        println("[VERIFY] ",name)
        child(project,joinpath(@__DIR__,"julia_pkg_transaction_smoke.jl"),name)
        println("[VERIFY PASS] ",name)
    end
end
function replace_files(src,dst)
    for f in files(src)
        tmp = tempname(dst)
        try
            cp(joinpath(src,f),tmp)
            mv(tmp,joinpath(dst,f);force=true)
        finally
            isfile(tmp) && rm(tmp)
        end
    end
    for f in setdiff(files(dst),files(src)); rm(joinpath(dst,f)); end
end
function main()
    all(a->a in ("--apply","--no-downgrade"),ARGS) || error("Supported arguments: --apply, --no-downgrade")
    apply = "--apply" in ARGS
    lock = GLOBAL * ".transaction-lock"
    mkpath(dirname(GLOBAL))
    mkdir(lock) # fail closed if another transaction or interrupted run left a lock
    try
        initialize_global_environment()
        initial = snapshot(GLOBAL); initialprefs = prefs(GLOBAL)
        mktempdir() do work
            preflight = joinpath(@__DIR__,"julia_pkg_dependency_preflight.jl")
            Pkg.activate(GLOBAL)
            direct = Pkg.project().dependencies
            critical = filter(n->haskey(direct,n),["JET","Debugger","OrdinaryDiffEq","Arpack","LinearSolve","ModelingToolkit","ForwardDiff","JSON","CSV","PlotlyBase","QuantumToolbox","IJulia","Plots","PyCall","PythonCall","RCall","CxxWrap","Clang","CEnum","KernelAbstractions","Polyester", "OhMyThreads", "ThreadsX", "FLoops", "Folds", "FoldsThreads", "Transducers", "ThreadPools", "LoopVectorization", "Hwloc", "MPI", "MPIPreferences", "Dagger"])
            excluded = String[]
            stage = ""; plan = Dict(); accepted = String[]; names = String[]
            round = 0
            while true
                round += 1
                stage = joinpath(work,"candidate-$(round)")
                println("[RECOVERY ROUND] ",round)
                withenv("JULIA_TRANSACTION_EXPORT"=>stage,"JULIA_INSTALL_SKIP_PLAN"=>nothing,"JULIA_TRANSACTION_RUNTIME_EXCLUDE"=>join(excluded,",")) do
                    child(GLOBAL,preflight,filter(==("--no-downgrade"),ARGS)...)
                end
                plan = TOML.parsefile(joinpath(stage,"transaction-plan.toml"))
                plan["initial"]==initial==snapshot(GLOBAL) || error("Global environment changed")
                plan["candidate"]==snapshot(stage) || error("Candidate hash mismatch")
                initialprefs==prefs(stage)==prefs(GLOBAL) || error("Preferences changed")
                accepted = String.(plan["accepted"])
                Set(plan["runtime_excluded"])==Set(excluded) || error("Runtime exclusion mismatch")
                isempty(intersect(accepted,excluded)) || error("Excluded package accepted")
                println("[PLAN TARGET] ",join(accepted,", "))
                println("[CONDITIONAL SKIP] ",join(plan["skipped"],", "))
                verify(stage,critical)
                failed = String[]
                for n in setdiff(accepted,critical)
                    try
                        verify(stage,[n])
                    catch err
                        err isa ProcessFailedException || rethrow()
                        n in ("JET","OrdinaryDiffEq","KernelAbstractions") && rethrow()
                        println("[RUNTIME FAILED] ",n,": ",sprint(showerror,err))
                        push!(failed,n)
                    end
                end
                plan["candidate"]==snapshot(stage) && initialprefs==prefs(stage) || error("Staged verification modified configuration")
                initial==snapshot(GLOBAL) && initialprefs==prefs(GLOBAL) || error("Global configuration changed during verification")
                if isempty(failed)
                    names = unique(vcat(critical,accepted))
                    break
                end
                append!(excluded,failed); unique!(excluded)
                println("[RUNTIME CONDITIONAL SKIP] ",join(excluded,", "))
                println("[REPLAN] Rebuild from original environment and retest all targets")
                rm(stage;recursive=true)
            end
            println("[FINAL RUNTIME SKIPS] ",join(excluded,", "))
            println("[FINAL SUMMARY] accepted=",length(accepted)," dependency_skips=",length(plan["skipped"])," runtime_skips=",length(excluded))
            Pkg.activate(stage)
            InstallIntegrity.full_cache()
            child(stage,joinpath(@__DIR__,"julia_depot_integrity_check.jl"))
            Pkg.activate(GLOBAL)
            println("[STAGED VERIFIED]")
            if !apply || isempty(accepted)
                println("[NO COMMIT] ",apply ? "No missing compatible packages" : "Dry run; use --apply to authorize a fresh verified transaction")
                return
            end
            backup = mktempdir(dirname(GLOBAL);prefix=basename(GLOBAL)*"-backup-",cleanup=false)
            for f in files(GLOBAL); cp(joinpath(GLOBAL,f),joinpath(backup,f)); end
            snapshot(backup)==initial || error("Backup verification failed")
            println("[BACKUP] ",backup)
            initial==snapshot(GLOBAL) && initialprefs==prefs(GLOBAL) || error("Global configuration changed before commit")
            try
                replace_files(stage,GLOBAL)
                snapshot(GLOBAL)==plan["candidate"] || error("Commit hash mismatch")
                verify(GLOBAL,names)
                InstallIntegrity.gate(;full=true)
                child(GLOBAL,joinpath(@__DIR__,"julia_depot_integrity_check.jl"))
                snapshot(GLOBAL)==plan["candidate"] && prefs(GLOBAL)==initialprefs || error("Post-commit configuration changed")
                println("[COMMIT PASS] ",length(accepted)," additional packages")
            catch err
                println("[ROLLBACK] ",sprint(showerror,err))
                replace_files(backup,GLOBAL)
                snapshot(GLOBAL)==initial || error("ROLLBACK FAILED; restore from $backup")
                println("[ROLLBACK PASS] Original project/manifest restored")
                rethrow()
            end
        end
    finally
        rm(lock;recursive=true)
    end
end
main()
