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
# install_compatible("Conda") # Legacy standalone environment manager; opt-in only.

# CondaPkg: Python environment management for PythonCall.
# install_compatible("CondaPkg") # PythonCall resolves this dependency automatically.

# PythonCall: call Python modules and functions from Julia.
# PythonCall: Interoperability with Python objects and modules.
install_compatible("PythonCall")

# PyCall: established Python bridge used by PyPlot.
# PyCall: Calls Python functions and libraries from Julia.
# Disabled: PyCallExt precompile failures and suspected PyCall/PythonCall kernel conflicts; prefer PythonCall.
# install_compatible("PyCall")

# R interoperability
# RCall requires a separately installed, compatible R environment.
# RCall: Interoperability with the R language and its packages.
# RCall: Access R packages (ggplot2, ggpubr, ggsci, scico, patchwork) from Julia.
# Use the existing R installation rather than installing a separate R runtime.
let r_home = get(ENV, "R_HOME", "")
    if (!isempty(r_home) && isdir(r_home)) || (isempty(r_home) && Sys.which("R") !== nothing)
        install_compatible("RCall") || @warn "RCall installation failed"
        # Advisory runtime verification; do not load RCall into the installer process.
        try
            probe = """
                using RCall
                println(rcopy(reval("R.version.string")))
                println(rcopy(reval(".libPaths()")))
                for pkg in ("ggplot2", "ggpubr", "ggsci", "scico", "patchwork")
                    ok = rcopy(rcall(:requireNamespace, pkg; quietly=true))
                    println(ok ? "[R PACKAGE OK] " : "[R PACKAGE MISSING] ", pkg)
                end
                """
            project = dirname(Base.active_project())
            child_test(project, probe) || error("RCall probe failed")
        catch err
            @warn "RCall runtime verification failed" exception=err
        end
    else
        @warn "R installation not found; skipping RCall" r_home
    end
end

# Java interoperability
# JavaCall requires a compatible Java/JVM installation and may have
# platform- or Julia-version-specific limitations.
# JavaCall: Calls Java classes and methods through the JVM.
install_compatible("JavaCall")

# Native C/C++ interoperability (conditional, preserve existing versions).
install_compatible("CxxWrap")
install_compatible("Clang")
install_compatible("CEnum")
# CBinding: retained as opt-in; Windows layout tests failed in 1.2.0.
# install_compatible("CBinding")

# Installation summary
julia_install_report(; python_bridges=true)

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
