using TOML

function check_depot_integrity()
    root = joinpath(first(DEPOT_PATH), "packages")
    bad = Set{String}()
    file_count = 0
    warnings = 0
    required = ("project.toml", "manifest.toml", "artifacts.toml", "juliaproject.toml", "juliamanifest.toml", "juliaartifacts.toml")

    if isdir(root)
        for (dir, _, files) in walkdir(root; follow_symlinks=false)
            for file in files
                endswith(lowercase(file), ".toml") || continue
                path = joinpath(dir, file)
                file_count += 1
                bytes = try
                    read(path)
                catch e
                    println("[READ ERROR] ", path, " : ", sprint(showerror, e))
                    push!(bad, path)
                    continue
                end
                if any(iszero, bytes)
                    println("[NULL_BYTES] ", path)
                    push!(bad, path)
                    continue
                end
                try
                    TOML.parse(String(bytes))
                catch e
                    parts = splitpath(relpath(path, root))
                    if length(parts) == 3 && lowercase(file) in required
                        println("[INVALID TOML] ", path, " : ", sprint(showerror, e))
                        push!(bad, path)
                    else
                        println("[TOML WARNING] ", path, " : ", sprint(showerror, e))
                        warnings += 1
                    end
                end
            end
        end
    end

    println("[DEPOT SCAN] TOML files=", file_count, " invalid=", length(bad), " warnings=", warnings)
    return isempty(bad) ? 0 : 2
end

exit(check_depot_integrity())
