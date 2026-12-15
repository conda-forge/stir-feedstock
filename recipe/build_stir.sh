# Build the STIR SWIG Python bindings against the installed libstir
set -exo pipefail

if [[ "$OSTYPE" == "darwin"* ]]; then
    # see https://conda-forge.org/docs/maintainer/knowledge_base/#newer-c-features-with-old-sdk
    export CXXFLAGS="${CXXFLAGS} -D_LIBCPP_DISABLE_AVAILABILITY"
fi

cmake ${CMAKE_ARGS} \
      -G "Ninja" \
      -S "${RECIPE_DIR}/python" \
      -B build_python \
      -D STIR_SOURCE_DIR="${SRC_DIR}" \
      -D PYTHON_DEST="${SP_DIR}" \
      -D Python_EXECUTABLE="${PYTHON}" \
      -D CMAKE_BUILD_TYPE=Release

cmake --build build_python --config Release
cmake --install build_python --config Release
