using LinearAlgebra, Test
println("Julia: ", VERSION)
@show Base.active_project() DEPOT_PATH Threads.nthreads(:default) Threads.nthreads(:interactive) Threads.ngcthreads() BLAS.get_num_threads()
@test Threads.nthreads(:default) == parse(Int, ARGS[1])
@test Threads.nthreads(:interactive) == parse(Int, ARGS[2])
@test Threads.ngcthreads() == parse(Int, ARGS[3])
x = zeros(Int, 100000)
Threads.@threads for i in eachindex(x)
    x[i] = i
end
@test sum(x) == 5000050000
println("[PASS] Runtime thread verification")
