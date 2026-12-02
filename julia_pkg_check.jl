include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
println("[DIRECT DEPENDENCIES]")
Pkg.status()
for name in ("IJulia", "Plots", "PlotlyJS", "RCall")
    println("[PACKAGE] ", name, ": ", get(Pkg.project().dependencies, name, "NOT REGISTERED"), " | ", Base.find_package(name))
end
println("[PROJECT] ", Base.active_project())
Pkg.status(; mode=Pkg.PKGMODE_MANIFEST, outdated=true)
for name in ["Unitful", "UnitfulLatexify", "Latexify", "Plots", "ModelingToolkit", "Symbolics", "MeshViz", "UnitfulRecipes", "StatsPlots", "PairPlots"]
    any(p -> p.name == name, values(Pkg.dependencies())) || continue
    println("[WHY] ", name)
    Pkg.why(name)
end
Pkg.precompile(; strict=true)
