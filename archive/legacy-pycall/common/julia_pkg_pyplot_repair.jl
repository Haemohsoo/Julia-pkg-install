# Explicit external-environment repair; never called automatically by a transaction.
using Pkg
all(a -> a in ("--install-matplotlib",), ARGS) || error("Supported argument: --install-matplotlib")
length(ARGS) <= 1 || error("Duplicate argument")
const GLOBAL = joinpath(first(DEPOT_PATH), "environments", "v$(VERSION.major).$(VERSION.minor)")
lock = GLOBAL * ".transaction-lock"
mkdir(lock)
try
    Pkg.activate(GLOBAL)
    Core.eval(Main, :(import PyCall))
    Core.eval(Main, quote
        python = String(PyCall.pyimport("sys").executable)
        println("[PYCALL PYTHON] ", python)
        println("[PYCALL LIBPYTHON] ", PyCall.libpython)
        println("[WINPYTHON CANDIDATE] ", get(ENV,"JULIA_INSTALL_WINPYTHON_EXE",""))
        isfile(python) || error("PyCall Python executable is unavailable")
        probe = `$(python) -c "import matplotlib; print(matplotlib.__version__)"`
        if success(probe)
            println("[PASS] matplotlib already available; no installation needed")
        elseif "--install-matplotlib" in ARGS
            println("[EXPLICIT REPAIR] Installing matplotlib into existing PyCall Python: ",python)
            run(`$(python) -m pip --version`)
            run(`$(python) -m pip install --no-user --upgrade-strategy only-if-needed matplotlib`)
            run(probe)
            println("[PASS] External Python probe; rerun transaction to verify PyPlot in a fresh Julia process")
        else
            println("[NO CHANGE] matplotlib probe failed; review Python path before authorizing --install-matplotlib")
        end
    end)
finally
    rm(lock; recursive=true)
end
