include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
Pkg.precompile(; strict=true)
exit(verify_plotting(; required=true) ? 0 : 1)
