# External WinPython (Windows)

Close Julia and Jupyter. Merge these files into the installer root. Run the existing install-all launcher; select NORMAL WinPython when prompted. No automatic pip installs or Conda fallback. Conda and CondaPkg declarations are retained as comments; PythonCall still pulls CondaPkg as a Julia dependency. Existing direct dependencies are not removed.

After installation, run `windows/julia_configure_external_python-ps1.bat` as administrator. It verifies PythonCall, NumPy and PythonPlot PNG output before offering persistent configuration. It updates depot startup.jl and matching local WinPython kernels (same executable and depot), with backups. Other kernels and --startup-file=no direct invocations need the two environment variables explicitly. The saved selection is reused by subsequent Windows installer runs. No global Windows variables are changed.

Existing .CondaPkg and caches are deliberately not deleted. After verifying normal REPL and notebook use, inspect and manually remove only the obsolete environment if no other project needs it. Other Conda-dependent packages may require additional Python modules; install those manually into WinPython if appropriate. No changes to macOS/Linux launchers or crash mitigation settings.

Static review only; Windows Julia runtime testing required.
