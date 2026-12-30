# Julia-pkg-install
## Native integration (Step 5J)
CxxWrap, Clang and CEnum are conditional targets with PRESERVE_ALL for their own installation. CBinding remains commented out (Windows layout failures). Existing CBinding is not removed. Use transactional installer dry run first. After installation, run windows/julia_pkg_native_verify-ps1.bat as administrator; it detects existing UCRT64 and dedicated vcpkg CMake/Ninja from configured roots. No tool installation. The native verification uses a temporary copy of Clang tests and requires direct CEnum.
