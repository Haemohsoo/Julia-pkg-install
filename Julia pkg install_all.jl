# Run each category independently with the same Windows logging runner.
steps = [
    "julia_pkg_01-essential.jl",
    "julia_pkg_10-dataformat.jl",
    "julia_pkg_20-languages.jl",
    "julia_pkg_30-plotting.jl",
    "julia_pkg_40-numerical.jl",
    "julia_pkg_50-etc.jl",
]
failed = String[]
for step in steps
    script = joinpath(@__DIR__, step)
    runner = joinpath(@__DIR__, "julia_install_logging.ps1")
    exe = joinpath(Sys.BINDIR, "julia.exe")
    cmd = addenv(`powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runner $ARGS`,
                 "JULIA_INSTALL_SCRIPT" => script, "JULIA_EXE" => exe)
    try
        success(run(ignorestatus(cmd))) || push!(failed, step)
    catch err
        push!(failed, step)
        @error "Step launcher failed" step exception=(err, catch_backtrace())
    end
end
println("Failed steps: ", isempty(failed) ? "none" : join(failed, ", "))
if !isempty(failed)
    exit(1)
end
