# Default to the cumulative transactional installer. Keep legacy verification
# and explicit category mode available for diagnostics.
if !("--verify-only" in ARGS || "--legacy-category" in ARGS)
    all(a -> a in ("--retry-failed", "--no-downgrade", "--apply"), ARGS) || error("Unsupported optimized installer argument")
    filter!(!=("--retry-failed"), ARGS)
    "--apply" in ARGS || push!(ARGS, "--apply")
    include(joinpath(@__DIR__, "julia_pkg_transactional_install.jl"))
    exit(0)
end
filter!(!=("--legacy-category"), ARGS)
include(joinpath(@__DIR__, "julia_install_timing.jl"))
# Run each category in a fresh Julia process on any supported platform.
steps = [
    "julia_pkg_01-essential.jl",
    "julia_pkg_10-dataformat.jl",
    "julia_pkg_20-languages.jl",
    "julia_pkg_30-plotting.jl",
    "julia_pkg_40-numerical.jl",
    "julia_pkg_50-etc.jl",
]
# Run preflight before any category can modify the project.
# Verification-only runs do not need an installation plan.
if !("--verify-only" in ARGS)
    mktempdir() do folder
        plan = joinpath(folder, "skip.txt")
        preflight = joinpath(@__DIR__, "julia_pkg_dependency_preflight.jl")
        cmd = `$(Base.julia_cmd()) --startup-file=no "--project=@v#.#" --color=no $preflight $ARGS`
        install_timed(() -> success(run(ignorestatus(addenv(cmd, "JULIA_INSTALL_SKIP_PLAN" => plan)))), "dependency-preflight") || error("Dependency preflight failed; no category installation started")
        isfile(plan) || error("Preflight did not produce a plan")
        ENV["JULIA_INSTALL_CONDITIONAL_SKIP"] = join(readlines(plan), ",")
        ENV["JULIA_INSTALL_ADAPTIVE_PLAN"] = "1"
    end
end
failed = String[]
for step in steps
    script = joinpath(@__DIR__, step)
    cmd = `$(Base.julia_cmd()) --startup-file=no "--project=@v#.#" --color=no $script $ARGS`
    try
        install_timed(() -> success(run(ignorestatus(cmd))), step) || push!(failed, step)
    catch err
        push!(failed, step)
        @error "Step launcher failed" step exception=(err, catch_backtrace())
    end
end
println("Failed steps: ", isempty(failed) ? "none" : join(failed, ", "))
if !isempty(failed)
    exit(1)
end
