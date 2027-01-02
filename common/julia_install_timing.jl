# Structured timing markers consumed by the Windows logging launcher.
function install_timed(f::Function, label::AbstractString)
    label = replace(label, r"[^A-Za-z0-9_. -]" => "_")
    println("[STEP BEGIN] ", label); flush(stdout)
    started = time_ns()
    status = "FAIL"
    try
        result = f()
        status = result === false ? "FAIL" : "PASS"
        return result
    finally
        println("[STEP END] ", status, " ", (time_ns()-started) / 1e9)
        flush(stdout)
    end
end
