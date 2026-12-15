# Standalone CMake project to build STIR's SWIG Python bindings against an
# already installed STIR (the libstir package). It sets the variables that
# STIR's top-level CMakeLists.txt would normally set, then reuses
# src/swig/CMakeLists.txt and examples/python/CMakeLists.txt from the STIR sources.
cmake_minimum_required(VERSION 3.18...4.0)
project(STIR_python LANGUAGES C CXX)

set(STIR_SOURCE_DIR "" CACHE PATH "Location of the STIR source tree")
if(NOT EXISTS "${STIR_SOURCE_DIR}/src/swig/CMakeLists.txt")
  message(FATAL_ERROR "STIR_SOURCE_DIR must point to the STIR source tree")
endif()

# STIRConfig.cmake calls find_package(Boost), which needs CMake's FindBoost module
# (libboost-headers has no BoostConfig.cmake), as in STIR's own build.
if(POLICY CMP0167)
  cmake_policy(SET CMP0167 OLD)
endif()

find_package(STIR CONFIG REQUIRED)
message(STATUS "Found STIR ${STIR_VERSION} in ${STIR_DIR}")

# STIR encodes its version as MMmmpp (e.g. 060500); swig/CMakeLists.txt uses it
foreach(part MAJOR MINOR PATCH)
  set(_v "${STIR_VERSION_${part}}")
  if(_v LESS 10)
    set(_v "0${_v}")
  endif()
  string(APPEND VERSION "${_v}")
endforeach()

# Find out which optional features the installed STIR was built with
# and set variables used by STIR's src/swig/CMakeLists.txt.
# (STIR_WITH_CUDA and parallelproj_FOUND are already set by STIRConfig.cmake.)
set (HAVE_ITK ${STIR_BUILT_WITH_ITK})
set (HAVE_HDF5 ${STIR_BUILT_WITH_HDF5})
if (nlohmann_json_FOUND)
  set(HAVE_JSON ON)
endif()
set (HAVE_LLN_MATRIX ${STIR_BUILT_WITH_LLN_MATRIX})
message(STATUS "STIR features: HAVE_ITK=${HAVE_ITK} HAVE_JSON=${HAVE_JSON} HAVE_LLN_MATRIX=${HAVE_LLN_MATRIX} "
               "STIR_WITH_CUDA=${STIR_WITH_CUDA} parallelproj_FOUND=${parallelproj_FOUND}")

include_directories(BEFORE "${STIR_INCLUDE_DIRS}")
# stir/format.h falls back to STIR's bundled {fmt} submodule if std::format is
# missing (e.g. MSVC here), but libstir does not install it. Use the source copy.
if(EXISTS "${STIR_SOURCE_DIR}/external_helpers/fmt/include")
  include_directories(AFTER "${STIR_SOURCE_DIR}/external_helpers/fmt/include")
endif()

set(BUILD_SWIG_PYTHON ON)
set(BUILD_DOCUMENTATION OFF)
# Only used for dependency tracking of swig-generated files
set(ALL_HEADERS "")

add_subdirectory("${STIR_SOURCE_DIR}/src/swig" swig)
add_subdirectory("${STIR_SOURCE_DIR}/examples/python" examples_python)
