using Pkg, TOML
const TARGETS = [
    ("Enzyme_jll", "up9kk", "d43970ceae4113ea7b4f32e5339b115f5b2cb5ad"),
    ("MicrosoftMPI_jll", "h8UGx", "fd57c2e6ad538430a51212e5e01e15f3d58e875e")]
function main()
    depot = first(DEPOT_PATH)
    for (pkg, slug, hex) in TARGETS
        hash = Base.SHA1(hex2bytes(hex))
        file = joinpath(depot,"packages",pkg,slug,"Artifacts.toml")
        isfile(file) || error("Missing metadata: $file")
        # Select the exact recorded artifact, including platform-specific tags.
        matches = Tuple{String,Dict{String,Any}}[]
        for (name, entries) in TOML.parsefile(file)
            for entry in (entries isa Vector ? entries : [entries])
                get(entry,"git-tree-sha1",nothing) == hex || continue
                push!(matches,(name,entry))
            end
        end
        isempty(matches) && error("Expected hash absent from $file")
        path = joinpath(depot,"artifacts",hex)
        if ispath(path)
            isdir(path) && Pkg.Artifacts.verify_artifact(hash; honor_overrides=false) || error("Existing invalid artifact; refusing overwrite: $path")
            println("[PASS_ALREADY] $pkg $hex")
            continue
        end
        # Exact hash recovery, not a fresh platform resolution. Use declared
        # upstream downloads and their SHA256, rather than importing JLL code.
        downloads = unique([(String(d["url"]),String(d["sha256"])) for (_,entry) in matches for d in get(entry,"download",[])])
        isempty(downloads) && error("No checksum-bearing downloads for $pkg")
        success = false
        for (url, sha) in downloads
            startswith(url,"https://") || error("Non-HTTPS artifact URL")
            occursin(r"^[0-9a-fA-F]{64}$",sha) || error("Invalid archive checksum")
            println("[DOWNLOAD] $pkg $hex")
            result = Pkg.Artifacts.download_artifact(hash,url,sha; verbose=true)
            if result === true
                success = true; break
            end
            println("[DOWNLOAD_FAILED] ",result)
            ispath(path) && error("Failed download left an artifact directory; inspect before retry")
        end
        success || error("Artifact download failed: $pkg")
        isdir(path) && Pkg.Artifacts.verify_artifact(hash; honor_overrides=false) || error("Final artifact verification failed: $pkg")
        println("[RESTORED] $pkg $hex")
    end
    println("[PASS] Both selected artifacts verified")
end
main()
