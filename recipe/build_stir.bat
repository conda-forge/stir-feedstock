:: Build the STIR SWIG Python bindings against the installed libstir
cmake %CMAKE_ARGS% -G "Ninja" ^
      -S "%RECIPE_DIR%\python" ^
      -B build_python ^
      -D STIR_SOURCE_DIR="%SRC_DIR%" ^
      -D PYTHON_DEST="%SP_DIR%" ^
      -D Python_EXECUTABLE="%PYTHON%" ^
      -D CMAKE_BUILD_TYPE=Release
if errorlevel 1 exit 1

cmake --build build_python --config Release
if errorlevel 1 exit 1

cmake --install build_python --config Release
if errorlevel 1 exit 1
