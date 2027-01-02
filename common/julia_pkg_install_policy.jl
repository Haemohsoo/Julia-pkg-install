# Package selection only; never alter installed package sources or artifacts.
const OPTIONAL_GROUPS = Dict(
    "native" => ["Clang", "CxxWrap"],
    "gpu_ml" => ["KernelAbstractions", "Flux", "Enzyme", "SciMLSensitivity", "Dagger"],
    "documentation" => ["Documenter", "TidierPlots"],
    "plotly_export" => ["PlotlyKaleido"],
    "mpi" => ["MPI", "MPIPreferences"],
)
function package_selection(names)
    mode = uppercase(strip(get(ENV,"JULIA_PACKAGE_INSTALL_MODE","FULL")))
    mode in ("FULL","ESSENTIAL","ON_DEMAND") || error("Invalid package installation mode: $mode")
    optional = Set(vcat(values(OPTIONAL_GROUPS)...))
    selected = if mode == "FULL"
        names
    elseif mode == "ESSENTIAL"
        filter(n -> !(n in optional), names)
    else
        tokens = filter(!isempty, strip.(split(get(ENV,"JULIA_ON_DEMAND_PACKAGES",""), ',')))
        isempty(tokens) && error("Specify on-demand groups or package names")
        wanted = String[]
        for token in tokens
            if haskey(OPTIONAL_GROUPS,token)
                append!(wanted,OPTIONAL_GROUPS[token])
            elseif token in names
                push!(wanted,token)
            else
                error("Unknown or unavailable package/group: $token")
            end
        end
        "Dagger" in wanted && push!(wanted,"KernelAbstractions")
        all(n -> n in names,wanted) || error("Selected group contains unavailable packages")
        filter(n -> n in wanted,names)
    end
    println("[PACKAGE MODE] ",mode)
    println("[DEFERRED CANDIDATES] ",join(setdiff(names,selected),", "))
    return selected
end
