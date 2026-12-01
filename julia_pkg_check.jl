using Pkg
Pkg.activate(joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)"))
println("[PROJECT] ", Base.active_project())
Pkg.status(; mode=Pkg.PKGMODE_MANIFEST, outdated=true)
for name in ["Unitful", "UnitfulLatexify", "Latexify", "Plots", "ModelingToolkit", "Symbolics", "MeshViz", "UnitfulRecipes", "StatsPlots", "PairPlots"]
    any(p -> p.name == name, values(Pkg.dependencies())) || continue
    println("[WHY] ", name)
    Pkg.why(name)
end
Pkg.precompile(; strict=true)
