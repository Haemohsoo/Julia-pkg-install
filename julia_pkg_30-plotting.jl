# Require an elevated Windows process before loading the installation helper.
if Sys.iswindows()
    is_admin = ccall((:IsUserAnAdmin, "shell32.dll"), stdcall, Cint, ()) != 0
    if !is_admin
        println(stderr, "[ERROR] Administrator privileges are required.")
        println(stderr, "Run the installation launcher as administrator and try again.")
        exit(1)
    end
end

using Pkg

# Use the same version-specific global project as the Julia REPL and IJulia.
# Pkg.activate("@v1.13") would instead activate a local directory.
plotting_project_dir = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
Pkg.activate(plotting_project_dir)
include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))

# Refuse to install into another project if the helper changes activation.
if normpath(abspath(Base.active_project())) != normpath(abspath(joinpath(plotting_project_dir, "Project.toml")))
    error("Unexpected active project: $(Base.active_project())")
end
println("[ACTIVE PROJECT] ", Base.active_project())

# JSON: Read shared journal_styles.json publication-style configurations.
# Register it directly, preserving all existing manifest package versions.
# An indirect dependency alone is not sufficient for `using JSON`.
if !haskey(Pkg.project().dependencies, "JSON")
    Pkg.add("JSON"; preserve=Pkg.PRESERVE_ALL)
end
haskey(Pkg.project().dependencies, "JSON") || error("JSON is not registered in the global project")
println("[JSON] ", Base.find_package("JSON"))
println("Installing packages for Julia ", VERSION)
####################################################
# https://juliapackages.com/

####################################################

# For general scientific plotting, the correct package is Plots, not Plot.






#####
# Plots.jl backend functions and required packages
#####
# Backend function	Function provided by	Backend package	Additional package required	Main purpose
# gr()	Plots.jl	GR.jl	None (GR is a dependency)	Fast general scientific plotting
# plotly()	Plots.jl	Built-in Plotly backend	None	Interactive browser plotting
# plotlyjs()	Plots.jl	PlotlyJS.jl	PlotlyJS.jl	Interactive 2D/3D plotting
# pythonplot()	Plots.jl	PythonPlot.jl	PythonPlot.jl	Python Matplotlib plotting
# unicodeplots()	Plots.jl	UnicodePlots.jl	UnicodePlots.jl	Terminal-based plotting
# pgfplotsx()	Plots.jl	PGFPlotsX.jl	PGFPlotsX.jl	LaTeX publication-quality plotting
# inspectdr()	Plots.jl	InspectDR.jl	InspectDR.jl	Engineering and signal visualization
# gaston()	Plots.jl	Gaston.jl	Gaston.jl	Gnuplot-based plotting
# hdf5()	Plots.jl	HDF5.jl	HDF5.jl	Plot data storage and reconstruction

#####
# Backend selection commands
#####
# using Plots
# gr()            # GR
# plotly()        # Built-in Plotly
# plotlyjs()      # PlotlyJS
# pythonplot()    # Matplotlib
# unicodeplots()  # UnicodePlots
# pgfplotsx()     # PGFPlotsX
# inspectdr()     # InspectDR
# gaston()        # Gaston
# hdf5()          # HDF5

#####
# 2. Legacy Plots.jl backend functions
#####
# Backend function	Function provided by Backend package	Additional package required	Modern alternative
# pyplot()			Plots.jl								PyPlot.jl		PyPlot.jl	pythonplot()
# pgfplots()		Plots.jl	PGFPlots.jl	PGFPlots.jl	pgfplotsx()
# gadfly()			Plots.jl	Gadfly.jl	Gadfly.jl	using Gadfly
# bokeh()			Plots.jl	Bokeh.jl	Bokeh.jl	plotlyjs()
# glvisualize()		Plots.jl	GLVisualize.jl	GLVisualize.jl	using GLMakie
# winston()			Plots.jl	Winston.jl	Winston.jl	gr()
# qwt()				Plots.jl	Qwt.jl	Qwt.jl	gr()
# immerse()			Plots.jl	Immerse.jl	Immerse.jl	using GLMakie

#####
# Recommended replacement packages
#####
# Legacy package	Recommended package		Installation recommendation
# PyPlot.jl			PythonPlot.jl			Keep both for backward compatibility
# PGFPlots.jl		PGFPlotsX.jl			Install PGFPlotsX only
# Gadfly.jl			Gadfly.jl				Keep as an independent plotting package
# Bokeh.jl			PlotlyJS.jl				Install PlotlyJS only
# GLVisualize.jl	GLMakie.jl				Install GLMakie only
# Winston.jl		GR.jl					Install GR only
# Qwt.jl			GR.jl					Install GR only
# Immerse.jl		GLMakie.jl				Install GLMakie only


####################################################
# julia plotting package
# https://juliastats.org/
# https://github.com/JuliaPlots
#
# In the Julia REPL, press the right square bracket (]) to enter Package Manager mode.
# https://stackoverflow.com/questions/51800232/error-using-pyplot-in-julia-v1-0-in-windows-10-x64
#(v1.0) pkg> add LaTeXStrings#master
# (v1.0) pkg> add PyPlot


# https://stackoverflow.com/questions/52175184/julia-1-0-0-on-windows-10-error-from-using-pyplot-the-python-package-matplot
# ENV["PYTHON"] = "c:\\full\\path\\to\\anaconda\\bin\\python"
# ENV["PYTHON"] = "D:\\Anaconda3\\pkgs\\python-3.8.5-h5fd99cc_1"
# using Pkg
# Pkg.build("PyCall")
# using PyPlot

# Shared plotting foundations
# ColorTypes: Core Julia types for representing colors.
install_compatible("ColorTypes")

# Colors: Color manipulation and color-space conversion.
install_compatible("Colors")

# ColorSchemes: Collections of color palettes and gradients.
install_compatible("ColorSchemes")

# Scientific figures and formatting
# LaTeXStrings: Convenient LaTeX-formatted strings for mathematical labels.
install_compatible("LaTeXStrings")

# Measures: Represents and combines physical layout measurements.
install_compatible("Measures")

# Contour: Computes contour lines from gridded scalar data.
install_compatible("Contour")

# https://stackoverflow.com/questions/46399480/julia-runtime-error-when-using-pyplot


# https://github.com/JuliaPy/PyPlot.jl/issues/278

# https://github.com/JuliaPy/PyCall.jl/issues/730
# Moved to julia_pkg_20-languages.jl: install_compatible("Conda")
# Load packages in your project when needed (avoids namespace conflicts): using Conda
# Disabled automatic environment modification: ENV["PATH"] = Conda.bin_dir(Conda.ROOTENV) * ";" * ENV["PATH"]
# PyPlot: Matplotlib plotting through the PyCall Python bridge.
install_compatible("PyPlot")
# Load packages in your project when needed (avoids namespace conflicts): using PyPlot

# https://github.com/JuliaPy/Conda.jl/pull/170


# https://scpo-compecon.github.io/CoursePack/Html/getting_started
# ] add IJulia InstantiateFromURL; precompile


#############################################################################
# https://github.com/jheinen/GR.jl
# GR: High-performance scientific plotting and graphics framework.
install_compatible("GR")
# Disabled automatic environment modification: Pkg.update("GR")
# Load packages in your project when needed (avoids namespace conflicts): using GR
# ] up GR
# histogram(randn(10000))

#############################################################################
# Plots related
#############################################################################
# https://docs.juliaplots.org/latest/install/
# https://github.com/JuliaPlots/Plots.jl
# Plots: Unified plotting interface supporting multiple backends.
# The package name is Plots; plot() is its plotting function.
# A separate package named Plot is not required.
install_compatible("Plots")
# Load packages in your project when needed (avoids namespace conflicts): using Plots

# https://github.com/JuliaPlots/StatsPlots.jl
# StatsPlots: Statistical plotting recipes for Plots.
install_compatible("StatsPlots")
# Load packages in your project when needed (avoids namespace conflicts): using StatsPlots

# Moved to julia_pkg_20-languages.jl: install_compatible("PyCall")
# already?
# Disabled automatic environment modification: Pkg.build("PyCall")
# Load packages in your project when needed (avoids namespace conflicts): using PyCall


###############################
# How to use Plots backend
###############################

# https://docs.juliaplots.org/latest/install/
# using PyPlot
# pyplot()

# Plotly packages are grouped in the dedicated Plotly section below.

# https://github.com/samuelcolvin/Bokeh.jl
# discontinued
# Bokeh: Legacy Julia interface to Bokeh interactive visualization.
# Pkg.add("Bokeh")
# using Bokeh

# https://gadflyjl.org/stable/
# Gadfly: Statistical graphics based on the grammar of graphics.
install_compatible("Gadfly")
# Load packages in your project when needed (avoids namespace conflicts): using Gadfly
# plot(y=[1,2,3])

# https://docs.juliaplots.org/latest/install/
# Tier 2 support backends:
# UnicodePlots: Terminal-based plots using Unicode characters.
install_compatible("UnicodePlots")
# Load packages in your project when needed (avoids namespace conflicts): using UnicodePlots

# Info: InspectDR not known to be compatible with current version of Plots.jl.
# InspectDR: Interactive plotting for scientific and engineering data.
# Pkg.add("InspectDR")
# using InspectDR





# https://juliapackages.com/p/winston
# Winston: 2D Plotting for Julia
# WARNING: using Winston.plot in module Main conflicts with an existing identifier.
# Winston: Legacy two-dimensional plotting library.
# Pkg.add("Winston")
# using Winston


# Plotly packages are grouped in the dedicated Plotly section below.

# https://github.com/samuelcolvin/Bokeh.jl
# discontinued
# Bokeh: Legacy Julia interface to Bokeh interactive visualization.
# Pkg.add("Bokeh")
# using Bokeh

# https://gadflyjl.org/stable/
# Gadfly: Statistical graphics based on the grammar of graphics.
# Disabled duplicate installation: Pkg.add("Gadfly")
# Load packages in your project when needed (avoids namespace conflicts): using Gadfly
# plot(y=[1,2,3])


# https://docs.juliaplots.org/latest/install/
# Tier 2 support backends:
# UnicodePlots: Terminal-based plots using Unicode characters.
# Disabled duplicate installation: Pkg.add("UnicodePlots")
# Load packages in your project when needed (avoids namespace conflicts): using UnicodePlots
# WARNING: using UnicodePlots.histogram in module Main conflicts with an existing identifier.

# https://github.com/ma-laforge/InspectDR.jl
# Smith chart
# Info: InspectDR not known to be compatible with current version of Plots.jl.
# InspectDR: Interactive plotting for scientific and engineering data.
# Pkg.add("InspectDR")
# using InspectDR


# https://juliapackages.com/p/winston
# Winston: 2D Plotting for Julia
# WARNING: using Winston.plot in module Main conflicts with an existing identifier.
# Winston: Legacy two-dimensional plotting library.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("Winston")
# Optional legacy package; disabled: using Winston

# https://juliapackages.com/p/opencv

# https://juliapackages.com/p/makie
# https://github.com/JuliaPlots/Makie.jl
#  GLMakie.jl, CairoMakie.jl and WGLMakie.jl (the backends);
# AbstractPlotting.jl (the bulk of the package); and StatsMakie.jl
# Makie: High-performance interactive and publication-quality visualization.
install_compatible("Makie")
# Load packages in your project when needed (avoids namespace conflicts): using Makie



# GKS: character ignored due to unicode error
# https://github.com/JuliaPlots/Plots.jl/issues/791
ENV["GKS_ENCODING"] = "utf-8"



# Julia Pkg resolves versions compatible with the current Julia environment.
# Individual failures are logged by install_compatible and do not stop this script.

####################################################
# Plotly related packages
####################################################
# Plotly package differences
# Package		Description
# Plotly		Older interface to Plotly's online services, 
#           	both local rendering and integration with an online Plotly account,
#           	Running add Plotly in the Julia package manager automatically installs both PlotlyJS.jl
#                  and PlotlyBase.jl
# PlotlyJS		Interactive Plotly.js visualization, Local visualization and general use:         
# PlotlyBase	Core trace, layout and figure definitions
#               PlotlyBase.jl -> PlotlyJS.jl -> Plotly.jl
# PlotlyKaleido	Static image export, including PNG, SVG and PDF
#               relies primarily on Kaleido_jll
# PlotlyLight	Lightweight interface to Plotly.js
#               PlotlyLight.jl has zero dependencies on PlotlyBase.jl, PlotlyJS.jl, or Plotly.jl. 
#               It is an independent, lightweight wrapper around plotly.js built for 
#               fast startup and minimal overhead
# ORCA	Legacy static image export engine

# using PlotlyJS: Uses the PlotlyJS package directly.
# plotlyjs(): Selects PlotlyJS as the rendering backend of the Plots package.
# must load Plots before calling plotlyjs()
# plotlyjs() is a function provided by Plots.jl, not PlotlyJS.jl.
# plotly() is also provided by Plots.jl

# Required package: Plots.


# Plots supports plotly() and plotlyjs() backends.
# Plotly.js is a JavaScript library; PlotlyJS is its Julia interface.

# PlotlyBase: Core Plotly chart data structures and layout definitions.
install_compatible("PlotlyBase")

# PlotlyJS: Interactive Plotly.js charts in Julia.
install_compatible("PlotlyJS")

# Plotly is a legacy online-service interface and is not required.
# installs PlotlyJS and PlotlyBase
# Deferred for later manual installation (legacy dependencies).
# install_compatible("Plotly")

# PlotlyKaleido: Static image export for Plotly figures using Kaleido.
install_compatible("PlotlyKaleido")

# PlotlyLight: Lightweight Julia interface to Plotly.js for interactive charts.
install_compatible("PlotlyLight")

###############################
# How to use plotly
###############################

#####
# Method 1. Using Plots with the PlotlyJS backend
#####
# using Plots
# 1. List all available backend names
# println(Plots.backends())
# plotlyjs()
# plot(1:10, rand(10))


# Required packages: Plots, PlotlyJS.
# You do not need to explicitly call using PlotlyJS.

#####
# Method 2. Using PlotlyJS directly
#####
# using PlotlyJS
# plot(scatter(x=1:10, y=rand(10)))

# Required package: PlotlyJS.
# You do not need using Plots or plotlyjs().

#####
# Method 3. Using the built-in Plotly backend
#####
# using Plots
# plotly()
# plot(1:10, rand(10))


####################################################
# Additional recommended packages (optional; uncomment to install)
####################################################

# Makie backends and grammar of graphics
# CairoMakie: Makie backend for static raster and vector graphics.
install_compatible("CairoMakie")

# GLMakie: OpenGL backend for interactive Makie graphics.
install_compatible("GLMakie")

# WGLMakie: WebGL backend for browser-based Makie visualization.
install_compatible("WGLMakie")

# AlgebraOfGraphics: Declarative grammar of graphics built on Makie.
install_compatible("AlgebraOfGraphics")





# PGFPlotsX: Creates LaTeX PGFPlots and TikZ graphics.
install_compatible("PGFPlotsX")



# Additional plotting tools
# VegaLite: Declarative statistical visualization using Vega-Lite.
install_compatible("VegaLite")

# GraphMakie: Graph and network plotting with Makie.
install_compatible("GraphMakie")

# GeoMakie: Geographic visualization and map projections with Makie.
install_compatible("GeoMakie")

# PairPlots: Pairwise distribution and correlation visualization.
install_compatible("PairPlots")

# Note: PlotlyJS provides interactive plots; PlotlyKaleido is for static exports.
# The historical ORCA backend is intentionally not enabled.

# ggplot2-style plotting in native Julia
# Gadfly is already installed above; TidierPlots provides ggplot2-like syntax.
# TidierPlots: ggplot2-inspired plotting syntax for Julia.
install_compatible("TidierPlots")

# RCall is installed and verified by julia_pkg_20-languages.jl.

# Additional scientific visualization packages (2026 recommendations)
# PythonPlot uses PythonCall, while the existing PyPlot uses PyCall.
# Keep PyPlot/PyCall for backward compatibility.
# Moved to julia_pkg_20-languages.jl: install_compatible("PythonCall")
# PythonPlot: Matplotlib plotting through the PythonCall bridge.
install_compatible("PythonPlot")

# Publication-quality scientific figures and vector graphics
# MakiePublication: Publication-oriented themes and utilities for Makie.
install_compatible("MakiePublication")

# GMT: Geospatial analysis and mapping through Generic Mapping Tools.
# Deferred pending standalone GMT and Julia import diagnostics.
# if recovery_mode() && get(ENV, "JULIA_RECOVER_GMT", "0") != "1"
#     println("[DEFERRED] GMT: optional native build; install separately after recovery")
#     push!(JULIA_INSTALL_SKIPPED, "GMT (deferred)")
# else
#     install_compatible("GMT")
# end

# Luxor: Two-dimensional vector drawing and graphics generation.
install_compatible("Luxor")

# PlotThemes: Predefined visual themes for Plots.
install_compatible("PlotThemes")

# UnitfulRecipes: Plotting recipes for quantities with physical units.
# Disabled: deprecated; use Unitful with Plots.
# install_compatible("UnitfulRecipes")

# Specialized scientific, image, and mesh visualization
# ComplexPlots: Visualization of complex-valued functions and data.
# Disabled: ComplexRegions API incompatibility.
# install_compatible("ComplexPlots")

# ImageView: Interactive viewing of image arrays.
install_compatible("ImageView")

# ImageShow: Display support for Julia images.
install_compatible("ImageShow")

# MeshViz: Visualization of geometric meshes and related spatial data.
# Disabled: Makie and Plots dependency downgrades.
# install_compatible("MeshViz")

# DelaunayTriangulation: Computes planar Delaunay triangulations and Voronoi diagrams.
install_compatible("DelaunayTriangulation")

# Network and graph visualization
# NetworkLayout: Layout algorithms for graphs and networks.
install_compatible("NetworkLayout")

# GraphRecipes: Graph plotting recipes for Plots.
install_compatible("GraphRecipes")

# Interactive exploration and animation
# DataVoyager: Interactive exploratory visualization of tabular data.
# Deferred: legacy dependency restrictions.
# install_compatible("DataVoyager")

# Javis: Programmatic creation of animated graphics.
# Disabled: major Luxor downgrade.
# install_compatible("Javis")

# Installation summary
julia_install_report(; plotting=true, plot_exports=true, python_bridges=true)

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
