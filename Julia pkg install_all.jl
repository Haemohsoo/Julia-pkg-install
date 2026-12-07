# Run each category independently with the same Windows logging runner.
steps = [
    "julia pkg install_01-essential.jl",
    "julia pkg install_02-dataformat.jl",
    "julia pkg install_03-languages1.jl",
    "julia pkg install_04-data visualization.jl",
    "julia pkg install_05-numerical.jl",
    "julia pkg install_10-etc.jl",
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
