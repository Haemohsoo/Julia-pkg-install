include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
project = dirname(Base.active_project())
println("[FINAL PRECOMPILE] ", project)
failed = String[]
child_test(project, "using Pkg; Pkg.precompile(; strict=true)") || push!(failed, "global precompile")
for pkg in sort!(collect(keys(Pkg.project().dependencies)))
    println("[VERIFY] ", pkg)
    verify_package(pkg) || push!(failed, pkg)
end
verify_plotting() || push!(failed, "plotting smoke test")
println("[FINAL FAILED] ", isempty(failed) ? "none" : join(failed, ", "))
println("[NOTE] Registrations retained even if runtime verification fails.")
exit(isempty(failed) ? 0 : 1)
