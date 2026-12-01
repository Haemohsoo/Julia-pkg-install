include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
exit(repair_plot_dependencies(; required=true) ? 0 : 1)
