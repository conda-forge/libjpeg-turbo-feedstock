@echo on

:: Static libraries are still built and shipped on Windows (unlike on Unix),
:: since downstream packages may link against them.
:: REQUIRE_SIMD makes a missing assembler / SIMD support a hard error instead
:: of a silent fallback to the much slower plain-C code paths.
cmake %CMAKE_ARGS% -G Ninja ^
    -B build_libjpeg -S "%SRC_DIR%" ^
    -D CMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    -D CMAKE_BUILD_TYPE=Release ^
    -D ENABLE_STATIC=1 ^
    -D ENABLE_SHARED=1 ^
    -D WITH_JPEG8=1 ^
    -D REQUIRE_SIMD=1 ^
    -D CMAKE_ASM_NASM_COMPILER=nasm
if errorlevel 1 exit 1

cmake --build build_libjpeg --parallel %CPU_COUNT%
if errorlevel 1 exit 1

:: Skip bmpsizetest, see build.sh. No tests when cross-compiling (win-arm64).
if not "%CONDA_BUILD_CROSS_COMPILATION%"=="1" (
    ctest --test-dir build_libjpeg --output-on-failure --parallel %CPU_COUNT% -E bmpsizetest
    if errorlevel 1 exit 1
)

cmake --install build_libjpeg
if errorlevel 1 exit 1
