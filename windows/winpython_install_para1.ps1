####################
# Shared user-editable WinPython parameters. Dot-source from callers.
####################


# =======================
# Path definitions: common paramters from F:\Free Software\Installer for Windows\chocolatey\Choco-pkg-install\choco_win10_sw_setup_para1.bat
# =======================
$SW_BASE_DIR      = 'G:\Software'
$LINUX_BASE_DIR   = Join-Path $SW_BASE_DIR 'Linux'
$NAS_BASE_DIR     = Join-Path $SW_BASE_DIR 'Freeware Nas'
$FREESW_BASE_DIR  = 'F:\Free Software'
$CHOCO_BAT_DIR    = Join-Path $FREESW_BASE_DIR 'Installer for Windows\chocolatey\Choco-pkg-install'
$SIMUL_SW_BASE_DIR = 'F:\Simulation SW'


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
$JULIA_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH 'Julia'
$R_INSTALL_PATH         = Join-Path $LANG_BASE_INSTALL_PATH 'R'
$RUBY_INSTALL_PATH      = Join-Path $LANG_BASE_INSTALL_PATH 'Ruby'
$OCTAVE_INSTALL_PATH    = Join-Path $LANG_BASE_INSTALL_PATH 'GNU Octave'
$BLUEJ_INSTALL_PATH     = Join-Path $LANG_BASE_INSTALL_PATH 'BlueJ'
$ANACONDA3_INSTALL_PATH = Join-Path $LANG_BASE_INSTALL_PATH 'Anaconda3'


#####
# vscode related definitions
#####
$VSCODE_CONF_PATH       = Join-Path $LANG_BASE_INSTALL_PATH 'VSCode'
$VSCODE_R_CONF_PATH = Join-Path $VSCODE_CONF_PATH 'R'
$VSCODE_RUBY_CONF_PATH = Join-Path $VSCODE_CONF_PATH 'Ruby'
$VSCODE_JULIA_CONF_PATH = Join-Path $VSCODE_CONF_PATH 'Julia'
$VSCODE_OCTAVE_CONF_PATH = Join-Path $VSCODE_CONF_PATH 'Octave'
$VSCODE_PYTHON_CONF_PATH = Join-Path $VSCODE_CONF_PATH 'Python'

#####
# library or numerical softwre folder
#####
$GNUPLOT_INSTALL_PATH    = Join-Path $LANG_BASE_INSTALL_PATH 'gnuplot'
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
# Jupyter Notebook directory definitions
#####
# Jupyter notebook working directory (NORMAL configuration; VENV copies mother).
# $MY_PYTHON3_NB_DIR = $MY_ROOT_DIR
#
# F:\Language\Python\Py2_JupyterNotebook
# F:\Language\Python\Py3_JupyterNotebook
$MY_PYTHON2_NB_DIR = Join-Path $LANG_BASE_DIR 'Python\Py2_JupyterNotebook'
$MY_PYTHON3_NB_DIR = Join-Path $LANG_BASE_DIR 'Python\Py3_JupyterNotebook'
$MY_JULIA_NB_DIR   = Join-Path $LANG_BASE_DIR 'Julia\Julia_JupyterNotebook'
$MY_R_NB_DIR       = Join-Path $LANG_BASE_DIR 'R\R_JupyterNotebook'
$MY_RUBY_NB_DIR    = Join-Path $LANG_BASE_DIR 'Ruby\Ruby_JupyterNotebook'
$MY_OCTAVE_NB_DIR  = Join-Path $LANG_BASE_DIR 'Octave\Octave_JupyterNotebook'


#####
# working directory
#####
# F:\Language\Python\Python_Working_Directory
$PYTHON_WORK_DIR = Join-Path $LANG_BASE_DIR 'Python\Python_Working_Directory'
$JULIA_WORK_DIR  = Join-Path $LANG_BASE_DIR 'Julia\Julia_Working_Directory'
$R_WORK_DIR      = Join-Path $LANG_BASE_DIR 'R\R_Working_Directory'
$RUBY_WORK_DIR   = Join-Path $LANG_BASE_DIR 'Ruby\Ruby_Working_Directory'
$OCTAVE_WORK_DIR = Join-Path $LANG_BASE_DIR 'Octave\Octave_Working_Directory'
$CPP_WORK_DIR     = Join-Path $LANG_BASE_DIR 'CPP\CPP_Working_Directory'
$JAMOVI_WORK_DIR  = Join-Path $LANG_BASE_DIR 'jamovi\jamovi_Working_Directory'
$KNIME_WORK_SPACE = Join-Path $LANG_BASE_DIR 'knime\knime-workspace'
$MATLAB_WORK_DIR  = Join-Path $LANG_BASE_DIR 'Matlab\Matlab_Working_Directory'
$VSCODE_WORK_DIR = Join-Path $LANG_BASE_DIR 'VSCode\VSCode_Working_Directory'
