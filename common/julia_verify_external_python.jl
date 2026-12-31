using PythonCall
import PythonPlot
sys = pyimport("sys")
actual = pyconvert(String, sys.executable)
expected = ENV["JULIA_PYTHONCALL_EXE"]
norm(p) = Sys.iswindows() ? lowercase(normpath(p)) : normpath(p)
@assert norm(actual) == norm(expected) "Python interpreter mismatch"
np = pyimport("numpy")
@assert pyconvert(Int, np.sum(np.arange(5))) == 10
mpl = pyimport("matplotlib")
fig = PythonPlot.figure()
PythonPlot.plot([1,2,3], [1,4,9])
mktempdir() do dir
    path = joinpath(dir,"probe.png")
    fig.savefig(path)
    @assert filesize(path) > 0
end
PythonPlot.close(fig)
println("[PASS] ", actual, " NumPy=", np.__version__, " Matplotlib=", mpl.__version__)
