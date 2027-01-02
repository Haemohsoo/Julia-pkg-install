include(joinpath(@__DIR__, "julia_install_timing.jl"))
# Stage 2: conditional subset planning. Stage 1: plan only. Pkg.add may download/build into the shared depot.
using Pkg
using TOML
using SHA
include(joinpath(@__DIR__, "julia_pkg_environment_init.jl"))
include(joinpath(@__DIR__, "julia_install_integrity.jl"))
include(joinpath(@__DIR__, "julia_pkg_install_policy.jl"))
const STEPS = ["01-essential", "10-dataformat", "20-languages", "30-plotting", "40-numerical", "50-etc"]
const NATIVE_STRICT = Set(["CxxWrap", "Clang", "CEnum", "Polyester", "OhMyThreads", "ThreadsX", "FLoops", "Folds", "FoldsThreads", "Transducers", "ThreadPools", "LoopVectorization", "Hwloc", "MPI", "MPIPreferences", "Dagger"])
const DISABLED_LEGACY = Set(["PyCall", "PyPlot", "ExcelReaders", "ExcelFiles"])
const MINIMUM = Dict("Unitful"=>v"1.29.0", "Latexify"=>v"0.16.17", "Plots"=>v"1.41.9", "Blink"=>v"0.12.9", "WebSockets"=>v"1.6.0")
files(dir) = sort(filter(f -> occursin(r"^(Julia)?(Project|Manifest)(-v[0-9.]+)?\.toml$", f), (isdir(dir) ? readdir(dir) : String[])))
snapshot(dir) = Dict(f=>bytes2hex(sha256(read(joinpath(dir,f)))) for f in files(dir))
versions() = Dict(u=>(p.name,p.version) for (u,p) in Pkg.dependencies() if p.version !== nothing)
function requirements()
    names = String["JSON"]
    for step in STEPS
        path = joinpath(@__DIR__, "julia_pkg_" * step * ".jl")
        for line in eachline(path)
            startswith(strip(line), "#") && continue
            occursin("install_compatible(", line) || continue
            m = match(r"^\s*(?:\w+\s*=\s*)?install_compatible\(\"([A-Za-z][A-Za-z0-9_]*)\"\)(?:\s*\|\|.*)?\s*$", line)
            isnothing(m) && error("Unsupported requirement syntax: $path: $line")
            push!(names, m.captures[1])
        end
    end
    r = get(ENV,"R_HOME", "")
    if !((!isempty(r) && isdir(r)) || (isempty(r) && Sys.which("R") !== nothing))
        filter!(!=("RCall"), names)
        println("[EXTERNAL WARNING] R not found; RCall omitted as in category script")
    end
    package_selection(unique(names))
end
# Every trial starts from the last accepted cumulative snapshot.
function main()
    ENV["JULIA_PKG_PRECOMPILE_AUTO"] = "0"
    ENV["IJULIA_NODEFAULTKERNEL"] = "1"
    empty!(LOAD_PATH); append!(LOAD_PATH, ["@", "@stdlib"])
    original = install_timed(() -> initialize_global_environment(), "initialize-environment")
    initial = snapshot(original)
    for f in keys(initial)
        occursin(r"(?m)^\s*path\s*=|^\s*\[(workspace|sources)(\.|\])", read(joinpath(original,f),String)) && error("Path/workspace/source dependency requires manual review: $f")
    end
    Pkg.activate(original)
    requested = requirements()
    direct = copy(Pkg.project().dependencies)
    missing = setdiff(requested, collect(keys(direct)))
    runtime_excluded = filter(!isempty, split(get(ENV,"JULIA_TRANSACTION_RUNTIME_EXCLUDE",""), ','))
    all(n->n in missing && !(n in ("JET","OrdinaryDiffEq","KernelAbstractions")), runtime_excluded) || error("Invalid runtime exclusion")
    # Lower priority packages are attempted last, not removed from declarations.
    sort!(missing; by=n -> n in ("JET", "OrdinaryDiffEq", "KernelAbstractions") ? 0 : n in ("Weave", "Arpack", "Dagger") ? 2 : 1, alg=Base.Sort.MergeSort)
    println("[REQUESTED] ", length(requested), ": ", join(requested, ", "))
    println("[MISSING] ", length(missing), ": ", join(missing, ", "))
    println("[NOTICE] Shared depot downloads/builds possible; no global TOML commit.")
    for n in ("JET", "OrdinaryDiffEq", "Arpack", "Weave")
        haskey(direct,n) && println("[RETAIN EXISTING] ", n)
    end
    for n in runtime_excluded; println("[RUNTIME EXCLUSION] ",n); end
    filter!(n->!(n in runtime_excluded),missing)
    accepted = String[]; skipped = String[]; unresolved = String[]
    plan = get(ENV, "JULIA_INSTALL_SKIP_PLAN", "")
    isempty(plan) || rm(plan; force=true)
    try
        mktempdir() do base
            for f in keys(initial); cp(joinpath(original,f),joinpath(base,f)); end
            for f in ("LocalPreferences.toml", "JuliaLocalPreferences.toml")
                isfile(joinpath(original,f)) && cp(joinpath(original,f),joinpath(base,f))
            end
            function trial(group)
                isempty(group) && return :pass
                Pkg.activate(base)
                before = versions(); olddirect = copy(Pkg.project().dependencies)
                "Dagger" in group && !haskey(olddirect,"KernelAbstractions") && return :conflict
                for strategy in (any(n->n in NATIVE_STRICT,group) ? (Pkg.PRESERVE_ALL,) : (Pkg.PRESERVE_ALL, Pkg.PRESERVE_DIRECT))
                    result = mktempdir() do stage
                        try
                            for f in files(base); cp(joinpath(base,f),joinpath(stage,f)); end
                            for f in ("LocalPreferences.toml", "JuliaLocalPreferences.toml")
                                isfile(joinpath(base,f)) && cp(joinpath(base,f),joinpath(stage,f))
                            end
                            Pkg.activate(stage)
                            println("[TRY] ", strategy, ": ", join(group, ", "))
                            install_timed(() -> Pkg.add([Pkg.PackageSpec(name=n) for n in group]; preserve=strategy), "pkg-add-$(strategy)-$(join(group, "-"))")
                            install_timed(() -> InstallIntegrity.gate(), "trial-integrity-$(join(group, "-"))")
                            after = versions(); current = Pkg.project().dependencies
                            introduced = intersect(DISABLED_LEGACY, setdiff(Set(p.name for p in values(Pkg.dependencies())), Set(n for (n,v) in values(before))))
                            isempty(introduced) || error("POLICY: disabled legacy dependency introduced: " * join(sort!(collect(introduced)), ", "))
                            if any(n->n in NATIVE_STRICT,group)
                                all(u->get(after,u,nothing)==before[u],keys(before)) || error("POLICY: native target changed existing dependencies")
                            end
                            for (n,u) in olddirect
                                get(current,n,nothing)==u || error("POLICY: direct dependency removed: $n")
                                if haskey(before,u)
                                    haskey(after,u) && after[u][2]==before[u][2] || error("POLICY: direct version changed: $n")
                                end
                            end
                            for n in group; haskey(current,n) || error("POLICY: missing target $n"); end
                            for (u,(n,v)) in after
                                if VERSION.major==1 && VERSION.minor==13 && haskey(MINIMUM,n) && v<MINIMUM[n]
                                    error("POLICY: protected minimum $n $v")
                                end
                                if haskey(before,u) && v<before[u][2]
                                    println("[INDIRECT DOWNGRADE] ",n,": ",before[u][2]," -> ",v)
                                    "--no-downgrade" in ARGS && error("POLICY: indirect downgrade $n")
                                end
                            end
                            Pkg.activate(base)
                            for f in setdiff(files(base),files(stage)); rm(joinpath(base,f)); end
                            for f in files(stage); cp(joinpath(stage,f),joinpath(base,f);force=true); end
                            :pass
                        catch err
                            (err isa InterruptException || err isa InstallIntegrity.IntegrityFailure) && rethrow()
                            msg=sprint(showerror,err); println("[TRIAL FAILED] ",msg)
                            occursin("Unsatisfiable requirements",msg) || occursin("POLICY:",msg) ? :conflict : :error
                        finally
                            Pkg.activate(base)
                        end
                    end
                    result==:pass && return :pass
                    result==:error && return :error
                end
                :conflict
            end
            function resolve_group(group)
                isempty(group) && return
                result=trial(group)
                if result==:pass
                    append!(accepted,group); println("[ACCEPTED GROUP] ",join(group,", "))
                elseif length(group)>1
                    mid=length(group)÷2
                    resolve_group(group[1:mid]); resolve_group(group[mid+1:end])
                elseif result==:conflict
                    append!(skipped,group); println("[CONDITIONAL SKIP] ",only(group))
                else
                    append!(unresolved,group); println("[UNRESOLVED ERROR] ",only(group))
                end
            end
            # Attempt high priority first, then ordinary targets, then optional targets.
            for group in (filter(n->n in ("JET","OrdinaryDiffEq","KernelAbstractions"),missing), filter(n->!(n in ("JET","OrdinaryDiffEq","KernelAbstractions","Weave","Arpack","Dagger")) && !(n in NATIVE_STRICT),missing), filter(n->n in ("Weave","Arpack"),missing), filter(n->n in NATIVE_STRICT && n!="Dagger",missing), filter(==("Dagger"),missing))
                limit = parse(Int, get(ENV, "JULIA_INSTALL_GROUP_SIZE", "0"))
                if limit > 0
                    for i in 1:limit:length(group)
                        resolve_group(group[i:min(i+limit-1,length(group))])
                    end
                else
                    resolve_group(group)
                end
            end
            # Retry conflicts once against the final cumulative candidate.
            retry=copy(skipped); empty!(skipped)
            for n in retry; resolve_group([n]); end
            Pkg.activate(base)
            all(n->haskey(Pkg.project().dependencies,n),accepted) || error("Cumulative plan lost an accepted package")
            println("[PLAN TARGET] ",join(accepted,", "))
            println("[CONDITIONAL SKIP] ",join(skipped,", "))
            println("[UNRESOLVED] ",join(unresolved,", "))
            println("[SUMMARY] accepted=",length(accepted)," skipped=",length(skipped)," unresolved=",length(unresolved))
            install_timed(() -> InstallIntegrity.full_cache(), "preflight-full-cache")
            exportdir = get(ENV,"JULIA_TRANSACTION_EXPORT", "")
            if !isempty(exportdir) && isempty(unresolved) && !any(n->n in skipped,("JET","OrdinaryDiffEq","KernelAbstractions"))
                snapshot(original)==initial || error("Global TOML changed before export")
                mkdir(exportdir)
                for f in readdir(base); isfile(joinpath(base,f)) && cp(joinpath(base,f),joinpath(exportdir,f)); end
                open(joinpath(exportdir,"transaction-plan.toml"),"w") do io
                    TOML.print(io, Dict("initial"=>initial,"candidate"=>snapshot(base),"accepted"=>accepted,"skipped"=>skipped,"runtime_excluded"=>runtime_excluded))
                end
            end
        end
        isempty(unresolved) || return 1
        any(n->n in skipped,("JET","OrdinaryDiffEq","KernelAbstractions")) && return 1
        snapshot(original)==initial || error("Global TOML changed")
        isempty(plan) || write(plan,join(skipped,"\n"))
        println("[PLAN PASS] Cumulative compatibility; runtime tests pending")
        return 0
    finally
        Pkg.activate(original)
        snapshot(original)==initial || error("Global TOML files changed during preflight")
        println("[GLOBAL TOML UNCHANGED] SHA256 verified")
    end
end
exit(main())
