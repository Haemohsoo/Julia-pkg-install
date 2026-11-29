using Pkg
include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
println("Installing language interoperability packages for Julia ", VERSION)
####################################################
# Language interoperability: Python, R, and Java
# These packages are installed here rather than in the graphics installer.
# PythonPlot and PyPlot remain in the graphics installer because they are plotting packages.
# PythonCall and PyCall can use different Python environments; configure them as needed.

# Python interoperability
# Conda is used by PyCall/PyPlot for Python environment management.
# Conda: Manages Conda environments and packages from Julia.
install_compatible("Conda")

# PythonCall: call Python modules and functions from Julia.
# PythonCall: Interoperability with Python objects and modules.
install_compatible("PythonCall")

# PyCall: established Python bridge used by PyPlot.
# PyCall: Calls Python functions and libraries from Julia.
install_compatible("PyCall")

# R interoperability
# RCall requires a separately installed, compatible R environment.
# RCall: Interoperability with the R language and its packages.
install_compatible("RCall")

# Java interoperability
# JavaCall requires a compatible Java/JVM installation and may have
# platform- or Julia-version-specific limitations.
# JavaCall: Calls Java classes and methods through the JVM.
install_compatible("JavaCall")

# Installation summary
julia_install_report()

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
