#!/bin/bash
set -ex

# We don't ship the static libraries, so don't build them. As a side effect
# this also avoids building the *-static command-line tools, one of which
# (cjpeg-static) fails to link on Linux because the vendored libspng pulls in
# libm (__fpclassifyf) but upstream only links libm into tjbench.
# The shared cjpeg tool has the same missing-libm issue, which we fix by
# appending -lm to the standard libraries for every C link below.
# REQUIRE_SIMD makes a missing assembler / SIMD support a hard error instead of
# a silent fallback to the much slower plain-C code paths.
cmake ${CMAKE_ARGS} -G Ninja \
      -B build_libjpeg -S "${SRC_DIR}" \
      -D CMAKE_INSTALL_PREFIX="${PREFIX}" \
      -D CMAKE_INSTALL_LIBDIR=lib \
      -D CMAKE_BUILD_TYPE=Release \
      -D ENABLE_STATIC=0 \
      -D ENABLE_SHARED=1 \
      -D WITH_JPEG8=1 \
      -D REQUIRE_SIMD=1 \
      -D CMAKE_ASM_NASM_COMPILER=nasm \
      -D CMAKE_C_STANDARD_LIBRARIES=-lm

cmake --build build_libjpeg --parallel "${CPU_COUNT}"

if [[ "${CONDA_BUILD_CROSS_COMPILATION}" != "1" ]]; then
  # Skip bmpsizetest: it is meant to check that the image readers/writers reject
  # oversized dimensions, but its "maximum valid size" cases actually drive a full
  # 65500x65500 encode through libspng/zlib, which pegs a CPU core for hours (the
  # PNG-writer case never returns in any reasonable time). Everything else runs.
  ctest --test-dir build_libjpeg --output-on-failure --parallel "${CPU_COUNT}" -E bmpsizetest
fi

cmake --install build_libjpeg

# Make sure no static libraries slipped into the package.
test ! -f "${PREFIX}/lib/libjpeg.a"
test ! -f "${PREFIX}/lib/libturbojpeg.a"
