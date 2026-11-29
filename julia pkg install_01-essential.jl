using Pkg
include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
println("Installing packages for Julia ", VERSION)
####################################################

# https://github.com/JuliaLang/IJulia.jl
# IJulia is a Julia-language backend combined with the Jupyter interactive environment (also used by IPython).
# IJulia: Jupyter kernel for interactive Julia notebooks.
install_compatible("IJulia")
# Load packages in your project when needed (avoids namespace conflicts): using IJulia

# Debugger
# https://github.com/JuliaDebug/Debugger.jl
# Debugger: Interactive source-level debugging for Julia.
install_compatible("Debugger")
# Load packages in your project when needed (avoids namespace conflicts): using Debugger


# Revise
# https://github.com/timholy/Revise.jl
# Revise: Reloads modified Julia code without restarting the session.
install_compatible("Revise")
# Load packages in your project when needed (avoids namespace conflicts): using Revise

# https://github.com/timholy/ProfileView.jl
# ProfileView: Graphical visualization of Julia profiling results.
# profileview is optional
# f you primarily use Jupyter Notebook, you could replace 
# ProfileView with ProfileCanvas to avoid the GTK dependency introduced by ProfileView.
# install_compatible("ProfileView")
# Load packages in your project when needed (avoids namespace conflicts): using ProfileView

# https://github.com/JuliaPerf/PProf.jl
# PProf: Exports and explores profiling data using pprof.
install_compatible("PProf")
# Load packages in your project when needed (avoids namespace conflicts): using Profile



# https://github.com/davidanthoff/ProfileVega.jl
# ProfileVega: Legacy Vega-based visualization of profiling results.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("ProfileVega")
# Optional legacy package; disabled: using ProfileVega


# https://github.com/tkluck/StatProfilerHTML.jl
# StatProfilerHTML: Generates HTML reports from statistical profiling data.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("StatProfilerHTML")
# Optional legacy package; disabled: using StatProfilerHTML



# https://github.com/kimikage/ProfileSVG.jl
# ProfileSVG: Exports profiling flame graphs as SVG graphics.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("ProfileSVG")
# Optional legacy package; disabled: using ProfileSVG


# https://github.com/JuliaMath/GSL.jl
# Julia wrapper for the GNU Scientific Library (GSL), for Julia v1.0+. Currently uses GSL v2.7.
# GSL: Julia bindings for the GNU Scientific Library.
install_compatible("GSL")
# Load packages in your project when needed (avoids namespace conflicts): using GSL

####################################################

####################################################
# Additional recommended packages (optional; uncomment to install)

####################################################
# Additional recommended packages - enabled
# Julia Pkg resolves versions compatible with the current Julia environment.
# Individual failures are logged by install_compatible and do not stop this script.

# Benchmarking and performance
# BenchmarkTools: Reliable execution-time and allocation benchmarking.
install_compatible("BenchmarkTools")

# TimerOutputs: Hierarchical timing and allocation reports for code sections.
install_compatible("TimerOutputs")

# FlameGraphs: Builds flame graph representations of profiling data.
install_compatible("FlameGraphs")

# Debugging and inspection
# Infiltrator: Lightweight interactive debugging at inserted breakpoints.
install_compatible("Infiltrator")

# Cthulhu: Interactive exploration of compiler inference and typed code.
install_compatible("Cthulhu")

# Static analysis and testing
# JET: Static analysis for potential errors and type inference problems.
install_compatible("JET")

# Aqua: Automated quality checks for Julia packages.
install_compatible("Aqua")

# TestEnv: Activates a package's test environment interactively.
install_compatible("TestEnv")

# ReTestItems: Runs test items with filtering and parallel execution.
install_compatible("ReTestItems")

# Development and documentation
# JuliaFormatter: Automatically formats Julia source code.
install_compatible("JuliaFormatter")

# Documenter: Builds documentation from Julia docstrings and Markdown.
install_compatible("Documenter")

# PkgTemplates: Generates Julia package project scaffolding.
install_compatible("PkgTemplates")

# PrecompileTools: Tools for precompiling representative workloads.
install_compatible("PrecompileTools")

# Preferences: Stores configurable package preferences.
install_compatible("Preferences")

# LoggingExtras: Composable logging filters, sinks and transformations.
install_compatible("LoggingExtras")

# OhMyREPL: Enhanced Julia REPL with syntax highlighting and other conveniences.
install_compatible("OhMyREPL")

# Installation summary
julia_install_report()

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
