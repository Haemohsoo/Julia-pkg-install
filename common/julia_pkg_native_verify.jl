using Test, Pkg
import CxxWrap, Clang, CEnum
println("[VERSIONS] ", pkgversion(CxxWrap), " / ", pkgversion(Clang), " / ", pkgversion(CEnum))
module NativeHello
using CxxWrap
@wrapmodule(() -> joinpath(CxxWrap.prefix_path(), "bin", "libhello.dll"))
function __init__()
    @initcxx
end
end
@test String(NativeHello.greet()) == "hello, world"
let dir = ENV["JULIA_NATIVE_TEST_DIR"]
    isdir(dir) || error("Native test directory does not exist: $dir")
    isempty(readdir(dir)) || error("Native test directory must be empty: $dir")
    src = joinpath(pkgdir(Clang), "test")
    cp(joinpath(src,"bitfield"),joinpath(dir,"bitfield"))
    code = read(joinpath(src,"test_bitfield.jl"),String)
    for (old,new) in ["import CMake_jll: cmake" => "using Test\ncmake() = ENV[\"JULIA_NATIVE_CMAKE\"]", "Sys.iswindows() ? \"bitfield.dll\"" => "Sys.iswindows() ? \"libbitfield.dll\"", "if build_libbitfield()" => "success = build_libbitfield()\n    @test success\n    if success"]
        occursin(old,code) || error("Clang test source changed; manual review required: $old")
        code = replace(code,old=>new)
    end
    file=joinpath(dir,"test_bitfield.jl"); write(file,code)
    withenv("CI"=>"true") do
        Base.include(Main,file)
    end
end
