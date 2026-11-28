#!/usr/bin/env bash
set -euxo pipefail

cat > Makefile.conf <<EOF
CONFIG := gcc
PREFIX := $PREFIX
ENABLE_READLINE := 0
ENABLE_PYOSYS := 1
PYOSYS_USE_UV := 0
PYTHON_EXECUTABLE := $PREFIX/bin/python3
PYBIND11_INCLUDE := $PREFIX/include
EOF

LINKFLAGS="$LDFLAGS" make -j"${CPU_COUNT:-2}" CC="$CC" CXX="$CXX" LD="$CXX" AR="$AR" \
    OPT_LEVEL=-O2 install
