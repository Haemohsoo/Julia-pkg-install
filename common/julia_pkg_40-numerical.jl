using Pkg
include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
println("Installing packages for Julia ", VERSION)
if !retry_only()
####################################################
# https://juliapackages.com/

####################################################


# https://juliastats.org
# https://github.com/JuliaStats

# Numerical foundations before higher-level solvers and modeling packages
# https://github.com/JuliaDiff/ChainRulesCore.jl
# ChainRulesCore: Core interfaces for defining automatic differentiation rules.
install_compatible("ChainRulesCore")
# Load packages in your project when needed (avoids namespace conflicts): using ChainRulesCore

# Matrix and array computation
# StaticArrays: Efficient fixed-size arrays and small matrix operations.
install_compatible("StaticArrays")

# https://github.com/JuliaDiff/ForwardDiff.jl
# ForwardDiff: Forward-mode automatic differentiation.
install_compatible("ForwardDiff")
# Load packages in your project when needed (avoids namespace conflicts): using ForwardDiff

# https://github.com/JuliaDiff/FiniteDifferences.jl
# FiniteDifferences: Numerical differentiation using finite differences.
install_compatible("FiniteDifferences")
# Load packages in your project when needed (avoids namespace conflicts): using FiniteDifferences

# https://github.com/JuliaDiff/ReverseDiff.jl
# ReverseDiff: Reverse-mode automatic differentiation.
install_compatible("ReverseDiff")
# Load packages in your project when needed (avoids namespace conflicts): using ReverseDiff

# https://github.com/JuliaDiff/ChainRules.jl
# ChainRules: Derivative rules for automatic differentiation systems.
install_compatible("ChainRules")
# Load packages in your project when needed (avoids namespace conflicts): using ChainRules

# StatsBase: Core statistical functions, sampling and summary statistics.
install_compatible("StatsBase")

# Statistics and automatic differentiation
# Distributions: Probability distributions and random sampling.
install_compatible("Distributions")

# Numerical linear algebra and transforms
# LinearSolve: Unified interface to linear system solvers.
install_compatible("LinearSolve")

# NonlinearSolve: Solvers for nonlinear equations and systems.
install_compatible("NonlinearSolve")

# Symbolic and physical computing
# Symbolics: Symbolic mathematical expressions and transformations.
install_compatible("Symbolics")

# Unitful: Physical quantities with units and dimensional checking.
install_compatible("Unitful")

# https://github.com/SciML/DifferentialEquations.jl
# DifferentialEquations.jl: Scientific Machine Learning (SciML) Enabled Simulation and Estimation
# DifferentialEquations: Unified ecosystem for solving differential equations.
install_compatible("DifferentialEquations")
# Load packages in your project when needed (avoids namespace conflicts): using DifferentialEquations



# https://github.com/JuliaDiff/TaylorSeries.jl
# TaylorSeries: Arithmetic and functions for truncated Taylor series.
install_compatible("TaylorSeries")
# Load packages in your project when needed (avoids namespace conflicts): using TaylorSeries






####################################################



# https://www.gen.dev/
# Gen is a general-purpose probabilistic programming system, embedded in Julia.
# pkg> add https://github.com/probcomp/Gen
# using Pkg; Pkg.test("Gen")
# Gen: Probabilistic programming and programmable inference.
install_compatible("Gen")
# Load packages in your project when needed (avoids namespace conflicts): using Gen

####################################################
# statistics


# https://github.com/JuliaStats/StatsModels.jl
#  Basic functionality for specifying, fitting, and evaluating statistical models in Julia.
# StatsModels: Formula-based specification of statistical models.
install_compatible("StatsModels")
# Load packages in your project when needed (avoids namespace conflicts): using StatsModels


# https://github.com/jump-dev/JuMP.jl
# JuMP is a domain-specific modeling language for mathematical optimization embedded in Julia
# JuMP: Algebraic modeling language for mathematical optimization.
install_compatible("JuMP")
# Load packages in your project when needed (avoids namespace conflicts): using JuMP





####################################################


# https://github.com/denizyuret/Knet.jl
# Knet (pronounced "kay-net") is the Koç University deep learning framework implemented
# in Julia by Deniz Yuret and collaborators.
# Knet: Legacy deep learning framework for Julia.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("Knet")
# Optional legacy package; disabled: using Knet

# https://juliapackages.com/p/tensorflow
# ERROR: LoadError: TensorFlow.jl does not support Windows.



####################################################
# GPU related
# https://juliagpu.org/

# Yao Extensible, Efficient Quantum Algorithm Design for Humans.
# https://github.com/QuantumBFS/Yao.jl
# Yao: Quantum circuit design and simulation.
install_compatible("Yao")
# Load packages in your project when needed (avoids namespace conflicts): using Yao

# Support for writing loop-based code that executes both on CPU and GPU
# https://github.com/vchuravy/GPUifyLoops.jl/
# GPU
# GPUifyLoops: Legacy tools for GPU-compatible loop programming.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("GPUifyLoops")
# Optional legacy package; disabled: using GPUifyLoops


# https://github.com/JuliaGPU/KernelAbstractions.jl
# KernelAbstractions: Portable computational kernels across CPU and GPU backends.
install_compatible("KernelAbstractions")

# Parallel computing: preserve existing dependency versions; no version pins.
install_compatible("Polyester")
install_compatible("OhMyThreads")
install_compatible("ThreadsX")
install_compatible("FLoops")
install_compatible("Folds")
install_compatible("FoldsThreads")
install_compatible("Transducers")
install_compatible("ThreadPools")
install_compatible("LoopVectorization")
install_compatible("Hwloc")
install_compatible("MPI")
install_compatible("MPIPreferences")

# Load packages in your project when needed (avoids namespace conflicts): using KernelAbstractions


# https://github.com/SciML/DiffEqGPU.jl
# DiffEqGPU: GPU acceleration for differential equation solving.
# Pkg.add("DiffEqGPU")
# using DiffEqGPU
# install error

####################################################
# Julia has built-in BLAS support, so you generally do not need to install a separate BLAS package.
#
# BLAS (Basic Linear Algebra Subprograms) provides optimized operations such as matrix multiplication, 
#  matrix-vector multiplication, and vector operations.



####################################################

####################################################
# Additional recommended packages (optional; uncomment to install)
# CUDA: NVIDIA GPU programming and array operations.
# Pkg.add("CUDA")

# AMDGPU: AMD GPU programming and array operations.
# Pkg.add("AMDGPU")

####################################################
# Additional recommended packages - enabled
# Julia Pkg resolves versions compatible with the current Julia environment.
# Individual failures are logged by install_compatible and do not stop this script.

# https://github.com/JuliaMath/GSL.jl
# Julia wrapper for the GNU Scientific Library (GSL), for Julia v1.0+. Currently uses GSL v2.7.
# GSL: Julia bindings for the GNU Scientific Library.
install_compatible("GSL")
# Load packages in your project when needed (avoids namespace conflicts): using GSL



# IterativeSolvers: Iterative algorithms for linear algebra problems.
install_compatible("IterativeSolvers")

# Krylov: Krylov subspace methods for linear systems and related problems.
install_compatible("Krylov")

# Arpack: Iterative eigenvalue and singular value computations.
# Arpack is attempted after OrdinaryDiffEq and QuantumOptics (conditional priority).

# FFTW: Fast Fourier transforms using the FFTW library.
install_compatible("FFTW")

# SpecialFunctions: Mathematical special functions such as gamma and Bessel functions.
install_compatible("SpecialFunctions")

# QuadGK: Adaptive one-dimensional Gauss-Kronrod quadrature.
install_compatible("QuadGK")

# HCubature: Adaptive multidimensional numerical integration.
install_compatible("HCubature")

# Optimization and equation solvers
# Optim: Numerical optimization algorithms for continuous problems.
install_compatible("Optim")

# Optimization: Unified interface to numerical optimization solvers.
install_compatible("Optimization")

# OptimizationOptimJL: Connects Optimization to Optim.jl algorithms.
install_compatible("OptimizationOptimJL")

# Roots: Numerical root finding for scalar functions.
install_compatible("Roots")

# NLsolve: Solves systems of nonlinear equations.
install_compatible("NLsolve")

# HiGHS: Interface to the HiGHS linear, mixed-integer and quadratic optimizer.
install_compatible("HiGHS")

# Ipopt: Interface to the Ipopt nonlinear optimization solver.
install_compatible("Ipopt")

# Differential equations and scientific computing
# OrdinaryDiffEq: Numerical solvers for ordinary differential equations.
install_compatible("OrdinaryDiffEq")

# StochasticDiffEq: Numerical solvers for stochastic differential equations.
install_compatible("StochasticDiffEq")

# DelayDiffEq: Numerical solvers for delay differential equations.
install_compatible("DelayDiffEq")

# BoundaryValueDiffEq: Solvers for differential equation boundary value problems.
install_compatible("BoundaryValueDiffEq")

# ModelingToolkit: Symbolic modeling and transformation of scientific systems.
install_compatible("ModelingToolkit")

# SciMLSensitivity: Sensitivity analysis and differentiation of scientific simulations.
# Deferred to compatibility-sensitive stage below: SciMLSensitivity



# HypothesisTests: Statistical hypothesis testing procedures.
install_compatible("HypothesisTests")

# GLM: Linear and generalized linear statistical models.
install_compatible("GLM")

# Zygote: Source-to-source reverse-mode automatic differentiation.
install_compatible("Zygote")

# Enzyme: Compiler-based automatic differentiation using LLVM.
# Deferred to compatibility-sensitive stage below: Enzyme

# https://github.com/JuliaStats/StatsKit.jl
# Bootstrap, CategoricalArrays, Clustering, CSV, DataFrames, Distances, Distributions,
# GLM, HypothesisTests, KernelDensity, Loess, MultivariateStats, StatsBase, TimeSeries
# StatsKit: Convenient collection of statistical and data analysis packages.
install_compatible("StatsKit")
# Load packages in your project when needed (avoids namespace conflicts): using StatsKit

# Machine learning and quantum simulation
# Flux: Machine learning and neural network framework.
install_compatible("Flux")

# Turing: Bayesian probabilistic programming and inference.
install_compatible("Turing")

# QuantumOptics: Simulation of quantum optical systems and dynamics.
install_compatible("QuantumOptics")
install_compatible("Arpack")

# QuantumToolbox: Numerical simulation of open and closed quantum systems.
install_compatible("QuantumToolbox")

# https://github.com/JuliaGPU/OpenCL.jl
# OpenCL: Cross-platform heterogeneous computing using OpenCL devices.
# Uses the OpenCL runtime; do not hardcode the external SDK directory.
# GPU driver and device availability must be verified separately.
install_compatible("OpenCL")

# Optional hardware-dependent GPU packages (enable only when needed):
# CUDA: NVIDIA GPU programming and array operations.
# install_compatible("CUDA")

# AMDGPU: AMD GPU programming and array operations.
# install_compatible("AMDGPU")


####################################################
# Additional numerical packages - enabled
# OpenBLAS is provided by Julia; MKL is an optional alternative backend.
# Installing MKL does not activate it automatically.

# BLAS backend
# MKL: Intel Math Kernel Library backend for BLAS and LAPACK.
install_compatible("MKL")


# BandedMatrices: Compact storage and operations for banded matrices.
install_compatible("BandedMatrices")

# BlockBandedMatrices: Structured matrices with block-banded sparsity.
install_compatible("BlockBandedMatrices")

# LinearMaps: Matrix-free representations of linear operators.
install_compatible("LinearMaps")

# SparseDiffTools: Sparse differentiation and Jacobian computation tools.
# Deferred to compatibility-sensitive stage below: SparseDiffTools

# Integration, interpolation and approximation
# Integrals: Unified interface to numerical integration methods.
install_compatible("Integrals")

# FastGaussQuadrature: Fast computation of Gaussian quadrature nodes and weights.
install_compatible("FastGaussQuadrature")

# Interpolations: Interpolation of gridded and sampled numerical data.
install_compatible("Interpolations")

# Polynomials: Polynomial representation, arithmetic and root finding.
install_compatible("Polynomials")

# ApproxFun: Function approximation using spectral expansions.
install_compatible("ApproxFun")

# Numerical accuracy and uncertainty
# IntervalArithmetic: Validated numerical computation using intervals.
install_compatible("IntervalArithmetic")

# DoubleFloats: Extended-precision floating-point arithmetic.
install_compatible("DoubleFloats")

# Measurements: Arithmetic with measurement uncertainties and error propagation.
install_compatible("Measurements")



# Dagger is optional and attempted after KernelAbstractions and other numerical packages.
install_compatible("Dagger")

end # regular numerical packages

# Compatibility-sensitive packages: separate transactions, Enzyme first.
# --retry-failed retries this known group without updating the regular list.
# --verify-only verifies registered packages without installing them.
enzyme_ok = install_compatible("Enzyme")
if enzyme_ok || verify_only()
    install_compatible("SciMLSensitivity")
else
    push!(JULIA_INSTALL_SKIPPED, "SciMLSensitivity (Enzyme verification failed)")
end
install_compatible("SparseDiffTools")

# Installation summary
julia_install_report()

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
