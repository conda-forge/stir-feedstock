# verbose shell output
set -xv

EXTRA_OPTS="-DDISABLE_HDF5:BOOL=OFF"

if [[ "$OSTYPE" == "darwin"* ]]; then
    # see https://conda-forge.org/docs/maintainer/knowledge_base/#newer-c-features-with-old-sdk
    CXXFLAGS="-D_LIBCPP_DISABLE_AVAILABILITY"
    export CXXFLAGS
fi

# disable HDF5 on osx_arm64 as it is bigendian, and STIR doesn't know how to handle that for GEHDF5
if [[ "$CONDA_TOOLCHAIN_HOST" == "arm"* ]]; then
  # sadly currently also need to disable ITK due to UCL/STIR#1165
  echo "Disabling HDF5 and ITK support in STIR"
  EXTRA_OPTS="-DDISABLE_HDF5:BOOL=ON -DDISABLE_ITK:BOOL=ON"
fi

# exclude more tests when using parallelproj with CUDA
if [[ ${cuda_compiler_version:-None} != "None" ]]; then
  CTEST_EXCLUDES="${CTEST_EXCLUDES}|parallelproj|test_blocks_on_cylindrical_projectors"
  # CMake gives .cu sources the C++ standard when CUDA_STANDARD is unset, and conda-forge
  # builds ROOT 6.42 as C++23, which nvcc < 13.3 lacks and nvcc 13.4 on aarch64 crashes on.
  EXTRA_OPTS="${EXTRA_OPTS} -DCMAKE_CUDA_STANDARD=20"
fi

echo "Excluding run-time tests ${CTEST_EXCLUDES}"

mkdir build && cd build

cmake ${CMAKE_ARGS} \
      -G "Ninja" \
      -D BUILD_SWIG_PYTHON:BOOL=OFF \
      -D CMAKE_POSITION_INDEPENDENT_CODE:BOOL=ON \
      -D CMAKE_BUILD_TYPE=Release \
      -D STIR_OPENMP=ON \
      -D GRAPHICS=None \
      $EXTRA_OPTS $SRC_DIR

cmake --build . --config Release

cmake --build . --target install --config Release

if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" || "${CROSSCOMPILING_EMULATOR}" != "" ]]; then
  ctest -C Release -E "(${CTEST_EXCLUDES})" --output-on-failure
fi

# Point STIR to its installed config and doc dirs via conda's env_vars.d.
# The directory names use the major.minor version, as in STIR's CMakeLists.txt.
IFS=. read -r STIR_MAJOR STIR_MINOR _ <<< "${PKG_VERSION}"
STIR_VERSION_MM="STIR-${STIR_MAJOR}.${STIR_MINOR}"
test -d "${PREFIX}/share/${STIR_VERSION_MM}/config" || exit 1
mkdir -p "${PREFIX}/etc/conda/env_vars.d"
cat > "${PREFIX}/etc/conda/env_vars.d/${PKG_NAME}.json" << EOF
{
  "STIR_CONFIG_DIR": "${PREFIX}/share/${STIR_VERSION_MM}/config",
  "STIR_DOC_DIR": "${PREFIX}/share/doc/${STIR_VERSION_MM}"
}
EOF
