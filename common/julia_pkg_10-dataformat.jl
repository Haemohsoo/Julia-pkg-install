using Pkg
include(joinpath(@__DIR__, "julia_pkg_install_helper.jl"))
println("Installing packages for Julia ", VERSION)
####################################################
# https://juliapackages.com/

####################################################
# https://dataframes.juliadata.org/stable/
# Its design and functionality are similar to those of pandas (in Python) and data.frame,
# data.table and dplyr (in R)
# DataFrames: Tabular data manipulation and analysis.
install_compatible("DataFrames")
# Load packages in your project when needed (avoids namespace conflicts): using DataFrames

# https://github.com/JuliaData/CSV.jl
# A fast, flexible delimited file reader/writer for Julia.
#] add CSV
# CSV: High-performance reading and writing of delimited text files.
install_compatible("CSV")
# Load packages in your project when needed (avoids namespace conflicts): using CSV


# https://juliapackages.com/p/excelfiles
# https://github.com/queryverse/ExcelFiles.jl
# after dataframe
# ExcelFiles: Loads Excel spreadsheets through the FileIO ecosystem.
# Disabled: ExcelFiles 0.6.1 requires ExcelReaders and indirectly PyCall. Use XLSX instead.
# install_compatible("ExcelFiles")
# using ExcelFiles, DataFrames
# Load packages in your project when needed (avoids namespace conflicts): using ExcelFiles


# https://felipenoris.github.io/XLSX.jl/stable/
# XLSX: Reads and writes Excel XLSX workbooks.
if !haskey(Pkg.project().dependencies, "XLSX")
    install_compatible("XLSX")
else
    println("[REUSE] XLSX (already registered; no upgrade)")
end
# Load packages in your project when needed (avoids namespace conflicts): using XLSX

# https://github.com/queryverse/ExcelReaders.jl
# ExcelReaders: Legacy Excel spreadsheet reading interface.
# Disabled: installed ExcelReaders 0.11.0 requires PyCall; prefer XLSX for modern Excel files.
# Optional legacy package; disabled to avoid compatibility failures: Pkg.add("ExcelReaders")
# Optional legacy package; disabled: using ExcelReaders



# https://github.com/JuliaData/RData.jl
# Read R data files (.rda, .RData) and optionally convert the contents into Julia equivalents.
# RData: Reads serialized R data files into Julia.
install_compatible("RData")
# Load packages in your project when needed (avoids namespace conflicts): using RData



####################################################
# https://github.com/JuliaHealth/PubMedMiner.jl
# This package provides a set of tools and examples to study co-occurrences/comorbidities in PubMed/Medline articles
# FortranFiles: Reads and writes Fortran-style binary records.
install_compatible("FortranFiles")
# Load packages in your project when needed (avoids namespace conflicts): using FortranFiles

####################################################

####################################################
# Additional recommended packages (optional; uncomment to install)
# JSON3: Fast JSON parsing and serialization.
# Pkg.add("JSON3")

# Parquet2: Reads and writes Apache Parquet columnar data files.
# Pkg.add("Parquet2")

# JLD2: Stores Julia objects in an HDF5-compatible file format.
# Pkg.add("JLD2")

# HDF5: Reads and writes hierarchical HDF5 scientific data files.
# Pkg.add("HDF5")

# MAT: Reads and writes MATLAB MAT files.
# Pkg.add("MAT")

# HTTP: HTTP client and server functionality.
# Pkg.add("HTTP")

# Tables: Common interface for tabular data sources and sinks.
# Pkg.add("Tables")

# https://arrow.apache.org/install/
# Arrow: Reads and writes Apache Arrow columnar data.
install_compatible("Arrow")
# Load packages in your project when needed (avoids namespace conflicts): using Arrow

# Installation summary
julia_install_report()

# Return a failure status after all packages have been attempted.
if abspath(PROGRAM_FILE) == abspath(@__FILE__) && !isempty(JULIA_INSTALL_FAILED)
    exit(1)
end
