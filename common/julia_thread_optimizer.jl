using Statistics, LinearAlgebra, Test
mutable struct Node
    children::Vector{Node}
end
tree(d) = Node(d == 0 ? Node[] : Node[tree(d-1), tree(d-1)])
function cpu!(y)
    Threads.@threads for i in eachindex(y)
        y[i] = sqrt(Float64(i)) + sin(Float64(i))^2
    end
    sum(y)
end
function gcwork!(forest)
    for _ in 1:4
        Threads.@threads for i in eachindex(forest)
            forest[i] = tree(10)
        end
        GC.gc(true)
    end
    length(forest)
end
function worker(mode)
    BLAS.set_num_threads(1)
    y = zeros(8_000_000)
    forest = Vector{Node}(undef,512)
    f = mode == "cpu" ? (() -> cpu!(y)) : (() -> gcwork!(forest))
    ref = f(); f()
    if mode == "cpu"
        @test isapprox(ref, sum(i -> sqrt(Float64(i))+sin(Float64(i))^2, eachindex(y)); rtol=1e-10)
    else
        @test ref == 512
    end
    times = Float64[]; gc = Float64[]
    for _ in 1:7
        GC.gc(true)
        r = @timed f()
        @test r.value == ref
        push!(times,r.time); push!(gc,r.gctime)
    end
    println("RESULT ", median(times), " ", median(gc))
end
function main()
    n = Sys.CPU_THREADS
    candidates = sort(unique(filter(x -> x <= n, [1,2,4,8,16,24,32,n])))
    julia = Base.julia_cmd()
    project = dirname(Base.active_project())
    function measure(t,g,mode)
        cmd = `$julia --startup-file=no --project=$project --threads=$t,1 --gcthreads=$g,0 $(@__FILE__) worker $mode`
        out = read(addenv(cmd,"OPENBLAS_NUM_THREADS"=>"1","OMP_NUM_THREADS"=>"1"),String)
        m = match(r"RESULT ([0-9.eE+-]+) ([0-9.eE+-]+)",out)
        @assert m !== nothing
        elapsed, gc = parse.(Float64,m.captures)
        println("Julia=$t GC=$g mode=$mode total_ms=$(1000elapsed) gc_ms=$(1000gc)")
        flush(stdout)
        elapsed
    end
    cpu = [(t,measure(t,1,"cpu")) for t in candidates]
    sort!(cpu;by=last)
    println("CPU ranking: ",cpu)
    results = Tuple{Int,Int,Float64}[]
    for (t,_) in first(cpu,min(2,length(cpu)))
        for g in sort(unique(filter(x -> x <= t,[1,2,4,8,12,16,max(1,t÷2)])))
            push!(results,(t,g,measure(t,g,"gc")))
        end
    end
    sort!(results;by=last)
    println("GC ranking: ",results)
    println("[CPU WINNER] ",first(cpu))
    println("[GC WINNER] ",first(results))
    println("[PASS] Benchmark only; no configuration applied")
end
if length(ARGS)>0 && ARGS[1]=="worker"
    worker(ARGS[2])
else
    main()
end
