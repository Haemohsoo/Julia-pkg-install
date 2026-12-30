name = only(ARGS)
occursin(r"^[A-Za-z][A-Za-z0-9_]*$",name) || error("Invalid package name")
# Evaluate at top level before running smoke tests to avoid world-age problems.
Core.eval(Main, Meta.parse("import " * name))
if name == "PyCall"
    Core.eval(Main, quote
        println("[PYCALL PYTHON] ", PyCall.pyimport("sys").executable)
        println("[PYCALL LIBPYTHON] ", PyCall.libpython)
        try
            println("[PYCALL MATPLOTLIB] ", PyCall.pyimport("matplotlib").__version__)
        catch err
            println("[PYCALL MATPLOTLIB WARNING] ", sprint(showerror,err))
            println("[REPAIR] Run julia_pkg_pyplot_repair-ps1.bat for diagnostics")
        end
    end)
elseif name == "PyPlot"
    Core.eval(Main, quote
        mktempdir() do dir
            PyPlot.plot([0,1],[0,1]); path=joinpath(dir,"test.png")
            PyPlot.savefig(path); PyPlot.close("all"); @assert filesize(path)>0
        end
    end)
elseif name == "CairoMakie"
    Core.eval(Main, quote
        mktempdir() do dir
            CairoMakie.activate!(); fig=CairoMakie.Figure(); ax=CairoMakie.Axis(fig[1,1]); CairoMakie.lines!(ax,[0,1],[0,1]); path=joinpath(dir,"test.png"); CairoMakie.save(path,fig); @assert filesize(path)>0
        end
    end)
elseif name == "OrdinaryDiffEq"
    Core.eval(Main, quote
        prob=OrdinaryDiffEq.ODEProblem((u,p,t)->-u,1.0,(0.0,1.0)); sol=OrdinaryDiffEq.solve(prob,OrdinaryDiffEq.Tsit5();abstol=1e-9,reltol=1e-9); @assert abs(sol.u[end]-exp(-1))<1e-6
    end)
end
println("[SMOKE PASS] ",name)
