####################
# Shared user-editable WinPython parameters. Dot-source from callers.
####################

#####
# common paramters from F:\Free Software\Installer for Windows\chocolatey\Choco-pkg-install\choco_win10_sw_setup_para1.bat
#####
$LANG_BASE_INSTALL_PATH  = 'D:\'
$LANG_BASE_INSTALL_PATH2 = 'E:\'
$LANG_BASE_DIR = "F:/Language"


#####
# Language installation paths (Windows)
#####
$WINPYTHON_INSTALL_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'winpython'
$R_INSTALL_PATH         = Join-Path $LANG_BASE_INSTALL_PATH 'R'
$RUBY_INSTALL_PATH      = Join-Path $LANG_BASE_INSTALL_PATH 'Ruby'
$JULIA_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH 'Julia'
$OCTAVE_INSTALL_PATH    = Join-Path $LANG_BASE_INSTALL_PATH 'GNU Octave'
$BLUEJ_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH 'BlueJ'
$GNUPLOT_INSTALL_PATH   = Join-Path $LANG_BASE_INSTALL_PATH 'gnuplot'


#####
# library or numerical softwre folder
#####
$OpenBLAS_INSTALL_PATH   = Join-Path $LANG_BASE_INSTALL_PATH2 'OpenBLAS'
$OpenCL_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH2 'OpenCL'
$MSYS2_INSTALL_PATH      = Join-Path $LANG_BASE_INSTALL_PATH2 'msys64'
$Miniforge3_INSTALL_PATH = Join-Path $LANG_BASE_INSTALL_PATH2 'Miniforge3'
$CUDA_INSTALL_PATH       = Join-Path $LANG_BASE_INSTALL_PATH2 'CUDA'
$VCPKG_INSTALL_PATH      = Join-Path $LANG_BASE_INSTALL_PATH2 'vcpkg'
$ONEAPI_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH2 'Intel\oneAPI'


#####
# Python package lists are maintained in common/python_pkg_config.py.
# This file remains standalone for language installers.
#####

# $MY_ROOT_DIR        = "$LANG_BASE_DIR/Python/IPython notebook/Py3 Notebook"
# $MY_ROOT_DIR        = "$LANG_BASE_DIR/Python/Py3_JupyterNotebook"
$MY_ROOT_DIR        = $LANG_BASE_DIR

#####
# Jupyter Notebook directories
#####
# Jupyter notebook working directory (NORMAL configuration; VENV copies mother).
# $MY_PYTHON3_NB_DIR = $MY_ROOT_DIR
#
# F:\Language\Python\Py2_JupyterNotebook
# F:\Language\Python\Py3_JupyterNotebook
$MY_PYTHON2_NB_DIR = Join-Path $LANG_BASE_DIR 'Python\Py2_JupyterNotebook'
$MY_PYTHON3_NB_DIR = Join-Path $LANG_BASE_DIR 'Python\Py3_JupyterNotebook'
$MY_R_NB_DIR       = Join-Path $LANG_BASE_DIR 'R\R_JupyterNotebook'
$MY_RUBY_NB_DIR    = Join-Path $LANG_BASE_DIR 'Ruby\Ruby_JupyterNotebook'
$MY_JULIA_NB_DIR   = Join-Path $LANG_BASE_DIR 'Julia\Julia_JupyterNotebook'
$MY_OCTAVE_NB_DIR  = Join-Path $LANG_BASE_DIR 'Octave\Octave_JupyterNotebook'


#####
# working directory
#####
# F:\Language\Python\Python_Working_Directory
$PYTHON_WORK_DIR = Join-Path $LANG_BASE_DIR 'Python\Python_Working_Directory'
$JULIA_WORK_DIR  = Join-Path $LANG_BASE_DIR 'Julia\Julia_Working_Directory'
$OCTAVE_WORK_DIR = Join-Path $LANG_BASE_DIR 'Octave\Octave_Working_Directory'
$R_WORK_DIR      = Join-Path $LANG_BASE_DIR 'R\R_Working_Directory'
$RUBY_WORK_DIR   = Join-Path $LANG_BASE_DIR 'Ruby\Ruby_Working_Directory'