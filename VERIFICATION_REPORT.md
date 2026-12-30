# Julia 1.13.6 — verification, 2026-12-30

User-reported runtime results before this patch: strict precompile passed; GR (Helvetica), PythonPlot, CairoMakie, PlotlyBase/Kaleido and VegaLite exports passed. WGLMakie standalone interactive rendering and HTML export passed; inline rendering remains unresolved. PythonCall 0.9.38 / NumPy 2.5.5 and RCall 0.14.15 / R 4.6.2 matrix tests had zero error. UCRT64 GCC/G++ 16.2.0 compiled DLLs after adding its bin directory to subprocess PATH; C and C++ numerical tests passed with zero error. PlotlyJS absent; SciPy, pandas and SymPy absent from managed Python. CxxWrap, GPU and parallel tests are not covered by this patch. Inline PlotlyBase interactivity and actual font selection not independently confirmed.

Patch scope: plotting smoke fallback, verification notebooks and documentation only. Package declarations, resolver policy and backup scripts unchanged. No package installation required to apply. Updated code has not been executed in Julia/Windows; rerun notebooks to validate.

## Native integration baseline (2026-12-30)
User logs: CxxWrap 0.17.5 official tests 842/842; Clang 0.19.3 official suite passed with bitfield skipped, isolated external-toolchain retest 8/8. CEnum 0.5.0 in isolated environment. GCC/G++ 16.2.0, vcpkg CMake 4.5.1 and Ninja 1.13.2 verified. CMake_jll DLL conflict unresolved; CBinding 1.2.0 layout failures deferred. New installer and verification launcher not executed on Windows.
