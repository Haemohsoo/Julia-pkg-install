Run notebooks individually in the existing Julia 1.13 kernel, in numerical order. Restart kernel between notebooks. No explicit Pkg.add/update/remove. Imports may initialize caches or Conda environments. Graphics exports use a temporary directory printed in notebook 03. GLMakie/WGLMakie display requires manual visual confirmation; PGFPlotsX tests TeX export only. Julia runtime not tested here. Upload executed notebooks for review.

2026-12-30: GR uses Helvetica; CairoMakie uses Liberation Sans. Added 03h PlotlyBase/Kaleido and 03i VegaLite. Notebook 04 uses PythonCall/RCall and standalone UCRT64 DLL tests; adjust msys2_root if needed. Inline rendering requires visual confirmation. Updated notebooks have not been executed on Windows.

04b: CxxWrap native invocation and Clang/CEnum imports. Full native bitfield verification is the separate Windows launcher.
