#!/usr/bin/env bash
set -euxo pipefail

library=$(cygpath -am "$LIBRARY_PREFIX")
build_library=$(cygpath -am "$BUILD_PREFIX/Library")
site_packages=$(cygpath -am "$SP_DIR")
python=$(cygpath -am "$PYTHON")
python_prefix=$(cygpath -am "$PREFIX")
python_tag=$("$python" -c 'import sys; print(f"{sys.version_info.major}{sys.version_info.minor}")')
python_include=$("$python" -c 'import pathlib, sysconfig; print(pathlib.Path(sysconfig.get_path("include")).as_posix())' | tr -d '\r')
pybind11_include=$("$python" -c 'import pathlib, pybind11; print(pathlib.Path(pybind11.get_include()).as_posix())' | tr -d '\r')
python_tag=${python_tag%$'\r'}
python_lib=
for libdir in "$python_prefix/libs" "$python_prefix/lib" "$library/lib"; do
    if [[ -f "$libdir/python$python_tag.lib" ]]; then
        python_lib="$libdir/python$python_tag.lib"
        break
    fi
done
test -n "$python_lib"
test -f "$python_include/Python.h"

tools=$PWD/conda-build-tools
mkdir -p "$tools"
printf '#!/usr/bin/env bash\nexec win_flex.exe "$@"\n' > "$tools/flex"
chmod +x "$tools/flex"
export PATH="$tools:$PATH"
tools_win=$(cygpath -am "$tools")

# Windows CPython does not include python-config. Use its installed import lib.
cat > "$tools/python-config" <<EOF
case "\$1" in
  --includes) echo -I"$python_include" ;;
  --ldflags) echo ;;
  --libs) echo "$python_lib" ;;
  *) exit 1 ;;
esac
EOF

# The makefiles use -lz, but the MSVC import library is named zlib.lib.
cp "$library/lib/zlib.lib" "$tools/libz.dll.a"
cat > Makefile.conf <<EOF
OS := MINGW
CONFIG := msys2-64
PREFIX := $library
ENABLE_READLINE := 0
ENABLE_PYOSYS := 1
PYOSYS_USE_UV := 0
PYTHON_EXECUTABLE := $python
PYTHON_CONFIG := bash $tools_win/python-config
PYTHON_CONFIG_FOR_EXE := \$(PYTHON_CONFIG)
PYTHON_CONFIG_EMBED_AVAILABLE := 0
PYTHON_DESTDIR := $site_packages
PYBIND11_INCLUDE := $pybind11_include
TCL_INCLUDE := $library/include
TCL_LIBS := $library/lib/tcl86t.lib
EOF

export CXXFLAGS="-I$library/include -I$build_library/share/winflexbison -Wa,-mbig-obj"
export LINKFLAGS="-L$tools_win -L$library/lib"
make -j"${CPU_COUNT:-2}" OS=MINGW CC=x86_64-w64-mingw32-gcc CXX=x86_64-w64-mingw32-g++ \
    LD=x86_64-w64-mingw32-g++ AR=x86_64-w64-mingw32-ar BISON=win_bison.exe \
    OPT_LEVEL=-O2 install

mv "$site_packages/pyosys/libyosys.so" "$site_packages/pyosys/libyosys.pyd"
rm "$library/lib/yosys/libyosys.so"
# The upstream launcher resolves relative shebangs from Library, one level
# above the script directory. A build-prefix path breaks after installation.
for tool in yosys-smtbmc yosys-witness; do
    sed -i '1c #!../python.exe' "$library/bin/$tool-script.py"
done
