#!/usr/bin/env bash
set -euxo pipefail

library=$(cygpath -am "$LIBRARY_PREFIX")
build_library=$(cygpath -am "$BUILD_PREFIX/Library")
site_packages=$(cygpath -am "$SP_DIR")
python=$(cygpath -am "$PYTHON")
python_prefix=$(cygpath -am "$PREFIX")
python_tag=$("$python" -c 'import sys; print(f"{sys.version_info.major}{sys.version_info.minor}")')

tools=$PWD/conda-build-tools
mkdir -p "$tools"
printf '#!/usr/bin/env bash\nexec win_flex.exe "$@"\n' > "$tools/flex"
chmod +x "$tools/flex"
export PATH="$tools:$PATH"
tools_win=$(cygpath -am "$tools")

# Windows CPython does not include python-config. Use its installed import lib.
cat > "$tools/python-config" <<EOF
case "\$1" in
  --includes) echo -I"$python_prefix/include" ;;
  --ldflags) echo -L"$python_prefix/libs" ;;
  --libs) echo "$python_prefix/libs/python$python_tag.lib" ;;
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
PYBIND11_INCLUDE := $library/include
PYTHON := ../../python.exe
TCL_INCLUDE := $library/include
TCL_LIBS := $library/lib/tcl86t.lib
EOF

export CXXFLAGS="-I$library/include -I$build_library/share/winflexbison -Wa,-mbig-obj"
export LINKFLAGS="-L$tools_win -L$library/lib"
make -j"${CPU_COUNT:-2}" CC=x86_64-w64-mingw32-gcc CXX=x86_64-w64-mingw32-g++ \
    LD=x86_64-w64-mingw32-g++ AR=x86_64-w64-mingw32-ar BISON=win_bison.exe \
    OPT_LEVEL=-O2 install

mv "$site_packages/pyosys/libyosys.so" "$site_packages/pyosys/libyosys.pyd"
rm "$library/lib/yosys/libyosys.so"
