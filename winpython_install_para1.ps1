# Shared user-editable WinPython parameters. Dot-source from callers.

# Language installation paths (Windows).
$LANG_BASE_INSTALL_PATH = 'D:\'
$WINPYTHON_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'winpython'
$R_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'R'
$RUBY_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'Ruby'
$JULIA_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'Julia'
$OCTAVE_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'GNU Octave'
$GNUPLOT_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'gnuplot'
$OpenCL_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'OpenCL'
$OpenBLAS_BASE_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'OpenBLAS'

# Essential packages: edit these lists to customize installation.
# Scientific packages are installed individually in priority order.
$EssentialPackages = @(
    'scipy'

    'numpy'

    'matplotlib'

    'pandas'

    'plotly'

    'seaborn'

	'octave_kernel'
)

# Spyder and Jupyter packages are resolved and installed together.
$JupyterPackages = @(
    'spyder'

    'spyder-kernels'

    'ipykernel'

    'jupyter'

    'notebook'

    'jupyterlab'

    'ipython'

    'ipywidgets'

    'jupyterlab_widgets'

    'widgetsnbextension'

    'jupyter_core'

    'jupyter_client'

    'jupyter_server'

    'nbformat'

    'nbconvert'
)

# Jupyter notebook working directory (NORMAL configuration; VENV copies mother).
$LANG_BASE_DIR = "F:/Language"

# $MY_ROOT_DIR        = "$LANG_BASE_DIR/Python/IPython notebook/Py3 Notebook"
# $MY_ROOT_DIR        = "$LANG_BASE_DIR/Python/Py3_JupyterNotebook"
$MY_ROOT_DIR        = $LANG_BASE_DIR
$MY_PYTHON3_NB_DIR = $MY_ROOT_DIR
$MY_R_NB_DIR      = "$LANG_BASE_DIR/R/R_JupyterNotebook"
$MY_RUBY_NB_DIR   = "$LANG_BASE_DIR/Ruby/Ruby_JupyterNotebook"
$MY_JULIA_NB_DIR  = "$LANG_BASE_DIR/Julia/Julia_JupyterNotebook"
$MY_OCTAVE_NB_DIR = "$LANG_BASE_DIR/Octave/Octave_JupyterNotebook"