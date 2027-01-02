include(joinpath(@__DIR__, "julia_install_timing.jl"))
# Shared Julia installer: resolve, update, precompile and verify.
using Pkg
using Dates

if !isdefined(@__MODULE__, :JULIA_INSTALL_ATTEMPTED)
const JULIA_INSTALL_ATTEMPTED = Set{String}()
const JULIA_INSTALL_FAILED = String[]
const JULIA_INSTALL_SKIPPED = String[]
const JULIA_INSTALL_READY = String[]
const JULIA_INSTALL_VERIFIED = String[]
const JULIA_INSTALL_WARNINGS = String[]
const JULIA_NATIVE_STRICT = Set(["CxxWrap", "Clang", "CEnum", "Polyester", "OhMyThreads", "ThreadsX", "FLoops", "Folds", "FoldsThreads", "Transducers", "ThreadPools", "LoopVectorization", "Hwloc", "MPI", "MPIPreferences", "Dagger"])
const JULIA_DISABLED_LEGACY = Set(["PyCall", "PyPlot", "ExcelReaders", "ExcelFiles"])

verify_only() = "--verify-only" in ARGS
retry_only() = "--retry-failed" in ARGS
recovery_mode() = get(ENV, "JULIA_INSTALL_RECOVERY", "0") == "1"

include(joinpath(@__DIR__, "julia_pkg_environment_init.jl"))

function prepare_global_project()
    # Use the depot and load path configured before Julia starts.
    # Direct invocations use Julia's native platform defaults.
    isempty(DEPOT_PATH) && error("No Julia depot configured")
    project = initialize_global_environment(; registry=!verify_only())
    ENV["JULIA_PROJECT"] = project
    ENV["IJULIA_NODEFAULTKERNEL"] = "1"
    println("[MODE] ", recovery_mode() ? "RECOVERY (no requested upgrades)" : "INSTALL / UPDATE")
    println("[DIRECT DEPENDENCIES] ", length(Pkg.project().dependencies))
    if length(Pkg.project().dependencies) <= 1
        println("[NOTICE] Global project is empty or nearly empty; cached files alone are not registered packages.")
    end
    println("[PROJECT] ", Base.active_project())
    println("[DEPOT] ", DEPOT_PATH)
    println("[LOAD_PATH] ", LOAD_PATH)
    backup = joinpath(project, "installer_backups", Dates.format(now(), "yyyymmdd-HHMMSS-sss"))
    if isdir(project)
        for file in readdir(project)
            if occursin(r"^(Julia)?(Project|Manifest)(-v[0-9.]+)?\.toml$", file)
                mkpath(backup)
                cp(joinpath(project, file), joinpath(backup, file))
            end
        end
    end
    println("[BACKUP] ", isdir(backup) ? backup : "No existing project files")
    # Avoid repeated whole-environment automatic precompilation after each update.
    ENV["JULIA_PKG_PRECOMPILE_AUTO"] = "0"
end

function install_compatible(name::AbstractString; min_julia=v"1.6.0", max_julia=nothing)
    pkg = String(name)
    if pkg in JULIA_DISABLED_LEGACY
        println("[DISABLED] ", pkg, ": prefer PythonCall/PythonPlot/XLSX")
        push!(JULIA_INSTALL_SKIPPED, pkg)
        return false
    end
    if VERSION < min_julia || (max_julia !== nothing && VERSION >= max_julia)
        println("[SKIP] ", pkg, ": Julia version outside requested range")
        push!(JULIA_INSTALL_SKIPPED, pkg)
        return false
    end
    if verify_only()
        if haskey(Pkg.project().dependencies, pkg)
            push!(JULIA_INSTALL_READY, pkg)
            return true
        end
        push!(JULIA_INSTALL_SKIPPED, pkg * " (not registered)")
        return false
    end
    if pkg == "Dagger" && !haskey(Pkg.project().dependencies, "KernelAbstractions") && !haskey(Pkg.project().dependencies, pkg)
        println("[CONDITIONAL SKIP] Dagger: KernelAbstractions must be installed first")
        push!(JULIA_INSTALL_SKIPPED, pkg)
        return false
    end
    pkg in JULIA_INSTALL_ATTEMPTED && return pkg in JULIA_INSTALL_READY
    push!(JULIA_INSTALL_ATTEMPTED, pkg)
    if pkg in split(get(ENV, "JULIA_INSTALL_CONDITIONAL_SKIP", ""), ',') && !haskey(Pkg.project().dependencies, pkg)
        println("[CONDITIONAL SKIP] ", pkg, ": excluded by dependency preflight")
        push!(JULIA_INSTALL_SKIPPED, pkg)
        return false
    end
    if (pkg in JULIA_NATIVE_STRICT || recovery_mode() || get(ENV,"JULIA_INSTALL_ADAPTIVE_PLAN","0")=="1") && haskey(Pkg.project().dependencies, pkg)
        println("[REUSE] ", pkg, " (already registered; no upgrade)")
        push!(JULIA_INSTALL_READY, pkg)
        return true
    end
    original = dirname(Base.active_project())
    ok = staged_transaction(original, "install-" * pkg) do stage
        if pkg in JULIA_NATIVE_STRICT
            install_timed(() -> Pkg.add(Pkg.PackageSpec(name=pkg); preserve=Pkg.PRESERVE_ALL), "package-operation-$pkg")
        elseif haskey(Pkg.project().dependencies, pkg)
            println("\n[UPDATE] ", pkg)
            install_timed(() -> Pkg.update(pkg), "package-operation-$pkg")
        else
            println("\n[INSTALL] ", pkg)
            if recovery_mode()
                # Prefer cached versions, but allow registry versions when needed.
                Pkg.offline(false)
                install_timed(() -> Pkg.add(Pkg.PackageSpec(name=pkg); preserve=Pkg.PRESERVE_DIRECT), "package-operation-$pkg")
            else
                install_timed(() -> Pkg.add(Pkg.PackageSpec(name=pkg); preserve=Pkg.PRESERVE_DIRECT), "package-operation-$pkg")
            end
        end
        pkg in JULIA_NATIVE_STRICT || protect_versions()
        if !recovery_mode()
            verify_package(pkg) || error("Package import failed: $pkg")
        end
    end
    if !ok && !(pkg in ("JET", "OrdinaryDiffEq", "KernelAbstractions")) && get(ENV, "JULIA_INSTALL_LAST_RESOLVER_CONFLICT", "0") == "1"
        println("[CONDITIONAL SKIP] ", pkg, ": resolver conflict; existing registration retained if present")
        push!(JULIA_INSTALL_SKIPPED, pkg)
        return false
    end
    push!(ok ? JULIA_INSTALL_READY : JULIA_INSTALL_FAILED, pkg)
    return ok
end

function installed_names()
    Set(info.name for info in values(Pkg.dependencies()))
end

function verify_package(pkg::String)
    # Fresh process avoids reusing modules loaded before dependency updates.
    code = "using Pkg; Pkg.precompile(ARGS[1]; strict=true); Base.require(Main, Symbol(ARGS[1])); println(\"[IMPORT OK] \", ARGS[1])"
    project = dirname(Base.active_project())
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$project --color=no -e $code $pkg`
    return timed_child(cmd)
end

const REPAIR_GROUP = ["ModelingToolkit", "Symbolics", "MeshViz", "UnitfulRecipes", "StatsPlots", "PairPlots", "Unitful", "Latexify", "Plots", "PlotlyJS", "PlotlyBase", "WebIO", "WebSockets", "Blink"]
const WORKING_VERSIONS = Dict("Unitful"=>v"1.29.0", "Latexify"=>v"0.16.17", "Plots"=>v"1.41.9", "Blink"=>v"0.12.9", "WebSockets"=>v"1.6.0")

project_files(dir) = !isdir(dir) ? String[] : filter(f -> occursin(r"^(Julia)?(Project|Manifest)(-v[0-9.]+)?\.toml$", f), readdir(dir))

# Bound fresh-process checks; Pkg.add/build itself is not covered by this timeout.
function timed_child(cmd)
    seconds = max(1, parse(Int, get(ENV, "JULIA_INSTALL_TEST_TIMEOUT", "900")))
    proc = run(pipeline(addenv(cmd, "JULIA_LOAD_PATH" => (Sys.iswindows() ? "@;@stdlib" : "@:@stdlib")); stdout=stdout, stderr=stderr); wait=false)
    started = time()
    try
        while process_running(proc)
            elapsed = time() - started
            if elapsed >= seconds
                println("[TIMEOUT] Child verification after ", seconds, " seconds")
                kill(proc)
                wait(proc)
                return false
            end
            sleep(1)
            if process_running(proc) && floor(Int, elapsed) % 30 == 0
                println("[WAIT] Verification elapsed: ", floor(Int, elapsed), " seconds")
                flush(stdout)
            end
        end
        ok = success(proc)
        println("[CHILD EXIT] ", proc.exitcode)
        return ok
    finally
        if process_running(proc)
            kill(proc)
            wait(proc)
        end
    end
end

function child_test(project, code)
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$project --color=no -e $code`
    return timed_child(cmd)
end

function verify_plotting(; required=false, export_files=false)
    direct = Pkg.project().dependencies
    # PlotlyJS is optional when dependency resolution skips it.
    if !haskey(direct, "PlotlyJS")
        needed = export_files ? ["PlotlyBase", "PlotlyKaleido"] : ["PlotlyBase"]
        if !all(n -> haskey(direct, n), needed)
            println("[SKIP] PlotlyBase fallback requires: ", join(needed, ", "))
            return !required
        end
        println("[TEST] PlotlyBase fallback (PlotlyJS absent)")
        code = raw"""
            import PlotlyBase
            x = collect(range(0, 2*pi; length=100))
            p = PlotlyBase.Plot([PlotlyBase.scatter(x=x, y=sin.(x))])
            println("[PLOT OBJECT OK] PlotlyBase")
            """
        if export_files
            code *= raw"""
                import PlotlyKaleido
                if haskey(ENV, "JULIA_INSTALL_KALEIDO_FALLBACK")
                    PlotlyKaleido.USE_KALEIDO_FALLBACK[] = ENV["JULIA_INSTALL_KALEIDO_FALLBACK"] == "1"
                end
                PlotlyKaleido.start()
                mktempdir() do folder
                    for ext in ("png", "pdf", "svg")
                        file = joinpath(folder, "test_plotlybase." * ext)
                        PlotlyKaleido.savefig(p, file)
                        isfile(file) && filesize(file) > 0 || error("Empty or missing export: " * ext)
                        println("[EXPORT OK] ", ext, " (", filesize(file), " bytes)")
                    end
                end
                """
        end
        return child_test(dirname(Base.active_project()), code)
    end
    needed = ["IJulia", "Plots", "PlotlyJS"]
    export_files && push!(needed, "PlotlyKaleido")
    if !all(n -> haskey(direct, n), needed)
        println("[SKIP] Plot test requires direct packages: ", join(needed, ", "))
        return !required
    end
    println("[TEST] PlotlyJS ", export_files ? "PNG/PDF/SVG export" : "plot object (no frontend)")
    code = raw"""
        if haskey(ENV, "JULIA_INSTALL_KALEIDO_FALLBACK") && Base.find_package("PlotlyKaleido") !== nothing
            import PlotlyKaleido
            PlotlyKaleido.USE_KALEIDO_FALLBACK[] = ENV["JULIA_INSTALL_KALEIDO_FALLBACK"] == "1"
        end
        """
    if export_files
        code *= raw"""
            import PlotlyKaleido
            PlotlyKaleido.restart(timeout=60, mathjax=false)
            PlotlyKaleido.is_running() || error("Kaleido failed to start")
            """
    end
    code *= raw"""
        using IJulia, Plots, PlotlyJS
        Plots.plotlyjs()
        p = Plots.plot(sin, 0, 2*pi; size=(800,500))
        println("[PLOT OBJECT OK]")
        """
    if export_files
        code *= raw"""
            mktempdir() do folder
                for ext in ("png", "pdf", "svg")
                    file = joinpath(folder, "test_plotly." * ext)
                    Plots.savefig(p, file)
                    isfile(file) && filesize(file) > 0 || error("Empty or missing export: " * ext)
                    println("[EXPORT OK] ", ext, " (", filesize(file), " bytes)")
                end
            end
            println("[EXPORT TEST OK] Temporary test files removed")
            """
    end
    return child_test(dirname(Base.active_project()), code)
end

# Minimum tested versions for the Julia 1.13 series; newer versions are allowed.
# Other Julia series use normal resolver constraints and runtime tests.
function protect_versions()
    VERSION.major == 1 && VERSION.minor == 13 || return
    for info in values(Pkg.dependencies())
        if haskey(WORKING_VERSIONS, info.name)
            minimum = WORKING_VERSIONS[info.name]
            println("[VERSION] ", info.name, " ", info.version, " (minimum tested: ", minimum, ")")
            info.version !== nothing && info.version >= minimum ||
                error("Protected dependency $(info.name) must be at least $minimum")
        end
    end
end

function dependency_versions()
    Dict(uuid => (info.name, info.version) for (uuid, info) in Pkg.dependencies() if info.version !== nothing)
end

function check_downgrades(before, direct_before)
    current = Pkg.project().dependencies
    for (name, uuid) in direct_before
        get(current, name, nothing) == uuid || error("Existing direct dependency removed or replaced: $name")
    end
    for (uuid, (name, version)) in dependency_versions()
        haskey(before, uuid) || continue
        old = before[uuid][2]
        version < old || continue
        println("[DOWNGRADE] ", name, ": ", old, " -> ", version)
        if uuid in values(direct_before) || "--no-downgrade" in ARGS
            error("Downgrade policy rejected $name: $old -> $version")
        end
    end
end

function verify_python_bridges()
    names = installed_names()
    for (bridge, wrapper) in (("PythonCall", "PythonPlot"), ("PyCall", "PyPlot"))
        bridge in names || continue
        direct = Pkg.project().dependencies
        prefix = haskey(direct, bridge) ? "import $bridge; B = $bridge" : haskey(direct, wrapper) ? "import $wrapper; B = $wrapper.$bridge" : nothing
        isnothing(prefix) && continue
        code = prefix * "; println(B.pyimport(\"sys\").executable); println(B.pyimport(\"math\").sqrt(2)); println(\"[PYTHON BRIDGE OK] $bridge\")"
        if !child_test(dirname(Base.active_project()), code)
            push!(JULIA_INSTALL_FAILED, bridge * " runtime test")
        end
    end
    direct = Pkg.project().dependencies
    a = haskey(direct, "PythonCall") ? "import PythonCall; PC = PythonCall" : haskey(direct, "PythonPlot") ? "import PythonPlot; PC = PythonPlot.PythonCall" : nothing
    b = haskey(direct, "PyCall") ? "import PyCall; PY = PyCall" : haskey(direct, "PyPlot") ? "import PyPlot; PY = PyPlot.PyCall" : nothing
    if !isnothing(a) && !isnothing(b)
        code = b * "; " * a * "; ext = Base.get_extension(PC, :PyCallExt); println(ext); isnothing(ext) && error(\"PyCallExt not loaded\")"
        if !child_test(dirname(Base.active_project()), code)
            push!(JULIA_INSTALL_WARNINGS, "PyCallExt interoperability test failed; separate bridge tests reported above")
        end
    end
end

function staged_transaction(operation, original, label)
    ENV["JULIA_INSTALL_LAST_RESOLVER_CONFLICT"] = "0"
    mkpath(original)
    before = dependency_versions()
    direct_before = copy(Pkg.project().dependencies)
    files = project_files(original)
    for f in files
        t = read(joinpath(original, f), String)
        if occursin(r"(?m)^\s*path\s*=", t) || occursin(r"(?m)^\[workspace\]", t) || occursin(r"(?m)^\[sources\]", t)
            @error "Path dependencies or workspace/sources detected; transaction refused"
            return false
        end
    end
    backuproot = joinpath(original, "installer_backups")
    mkpath(backuproot)
    backup = mktempdir(backuproot; prefix="transaction-", cleanup=false)
    for f in files
        cp(joinpath(original,f), joinpath(backup,f))
    end
    println("[BACKUP] ", backup)
    mktempdir(original; prefix="install-stage-") do stage
        committed = false
        try
            for f in files
                cp(joinpath(original,f), joinpath(stage,f))
            end
            Pkg.activate(stage)
            println("[STAGED] ", label)
            operation(stage)
            introduced = intersect(JULIA_DISABLED_LEGACY, setdiff(installed_names(), Set(n for (n,v) in values(before))))
            isempty(introduced) || error("Disabled legacy dependency introduced: " * join(sort!(collect(introduced)), ", "))
            check_downgrades(before, direct_before)
            if label in ("install-" .* collect(JULIA_NATIVE_STRICT))
                after = dependency_versions()
                all(u -> get(after,u,nothing)==before[u], keys(before)) || error("Native package changed existing dependencies")
            else
                protect_versions()
            end
            if !recovery_mode() || label == "plot-repair"
                child_test(stage, "using Pkg; Pkg.precompile(; strict=true)") || error("Staged strict precompile failed")
                verify_plotting() || error("Staged plotting test failed")
            end
            Pkg.activate(original)
            project_files(original) == files || error("Global project file set changed")
            all(f -> read(joinpath(original,f)) == read(joinpath(backup,f)), files) || error("Global project changed")
            committed = true
            stagedfiles = project_files(stage)
            for f in setdiff(files, stagedfiles)
                rm(joinpath(original,f))
            end
            for f in stagedfiles
                cp(joinpath(stage,f), joinpath(original,f); force=true)
            end
            Pkg.activate(original)
            if !recovery_mode() || label == "plot-repair"
                child_test(original, "using Pkg; Pkg.precompile(; strict=true)") || error("Global strict precompile failed")
                verify_plotting() || error("Global plotting test failed")
            end
            println("[ACCEPTED] ", label)
            return true
        catch err
            if committed
                for f in setdiff(project_files(original), files)
                    rm(joinpath(original,f))
                end
                for f in files
                    cp(joinpath(backup,f), joinpath(original,f); force=true)
                end
                println("[ROLLBACK] Global TOML files restored")
            else
                println("[REJECTED] Global TOML files unchanged")
            end
            err isa InterruptException && rethrow()
            if occursin("Unsatisfiable requirements detected", sprint(showerror, err))
                ENV["JULIA_INSTALL_LAST_RESOLVER_CONFLICT"] = "1"
            end
            @error "Transaction failed" operation=label exception=(err, catch_backtrace())
            return false
        finally
            Pkg.activate(original)
        end
    end
end

function repair_plot_dependencies(; required=false)
    original = dirname(Base.active_project())
    staged_transaction(original, "plot-repair") do stage
        group = filter(n -> n in installed_names(), REPAIR_GROUP)
        println("[STAGED UPDATE] ", join(group, ", "))
        isempty(group) || Pkg.update(group; mode=Pkg.PKGMODE_MANIFEST)
        protect_versions()
        verify_plotting(; required=required) || error("Plotting test failed")
    end
end

function julia_install_report(; plotting=false, plot_exports=false, python_bridges=false)
    export_status = plot_exports ? "DEFERRED" : "NOT REQUESTED"
    if recovery_mode()
        println("[RECOVERY] Registrations committed; runtime verification deferred to final recovery pass.")
    else
    for pkg in JULIA_INSTALL_READY
        println("\n[VERIFY] ", pkg)
        try
            if verify_package(pkg)
                push!(JULIA_INSTALL_VERIFIED, pkg)
            else
                push!(JULIA_INSTALL_FAILED, pkg)
            end
        catch err
            err isa InterruptException && rethrow()
            push!(JULIA_INSTALL_FAILED, pkg)
            @warn "Verification failed" package=pkg exception=(err, catch_backtrace())
        end
    end
    if plot_exports
        try
            export_status = verify_plotting(; required=true, export_files=true) ? "PASS" : "FAIL"
        catch err
            err isa InterruptException && rethrow()
            export_status = "FAIL"
            @warn "Plot export verification failed" exception=(err, catch_backtrace())
        end
        if export_status == "FAIL"
            push!(JULIA_INSTALL_FAILED, "Plotly PNG/PDF/SVG export test")
            push!(JULIA_INSTALL_WARNINGS, "Plotly export verification failed")
        end
    elseif plotting && !verify_plotting()
        push!(JULIA_INSTALL_FAILED, "Plotting smoke test")
    end
    python_bridges && verify_python_bridges()
    println("[FINAL STRICT PRECOMPILE]")
    if !child_test(dirname(Base.active_project()), "using Pkg; Pkg.precompile(; strict=true)")
        push!(JULIA_INSTALL_FAILED, "Final strict precompile")
    end
    end # normal-mode runtime verification
    println("\n[COMPATIBILITY STATUS]")
    if !isempty(JULIA_INSTALL_READY)
        Pkg.status(JULIA_INSTALL_READY; mode=Pkg.PKGMODE_MANIFEST, outdated=true)
    end
    println("\n========== INSTALLATION REPORT ==========")
    println("Julia version: ", VERSION)
    println("Global project: ", Base.active_project())
    println("Direct dependencies: ", length(Pkg.project().dependencies))
    println("Verified: ", isempty(JULIA_INSTALL_VERIFIED) ? "none" : join(JULIA_INSTALL_VERIFIED, ", "))
    println("Failed: ", isempty(JULIA_INSTALL_FAILED) ? "none" : join(unique(JULIA_INSTALL_FAILED), ", "))
    println("Skipped: ", isempty(JULIA_INSTALL_SKIPPED) ? "none" : join(JULIA_INSTALL_SKIPPED, ", "))
    plot_exports && println("Plotly PNG/PDF/SVG export: ", export_status)
    println("Warnings: ", isempty(JULIA_INSTALL_WARNINGS) ? "none" : join(JULIA_INSTALL_WARNINGS, ", "))
end

prepare_global_project()
end # helper already loaded
