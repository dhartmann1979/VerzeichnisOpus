#!/bin/sh
# Baut VerzeichnisOpus fuer AmigaOS 68k und AROS x86_64 mit den amigadev-Docker-Images.
#   ./build.sh            beide Ziele
#   ./build.sh m68k       nur AmigaOS 68k
#   ./build.sh aros       nur AROS x86_64
set -e
cd "$(dirname "$0")"
mkdir -p out
target=${1:-all}
if [ "$target" = all ] || [ "$target" = m68k ]; then
  docker run --rm -v "$PWD":/work -w /work amigadev/crosstools:m68k-amigaos \
    m68k-amigaos-gcc -Os -m68020 -Wall -Wno-pointer-sign -Wno-format-truncation -noixemul -fomit-frame-pointer -o out/VerzeichnisOpus.68k src/vopus.c -lamiga
  docker run --rm -v "$PWD":/work -w /work amigadev/crosstools:m68k-amigaos \
    m68k-amigaos-gcc -Os -m68000 -Wall -Wno-pointer-sign -Wno-format-truncation -noixemul -fomit-frame-pointer -o out/VerzeichnisOpus.000 src/vopus.c -lamiga
fi
if [ "$target" = all ] || [ "$target" = aros ]; then
  # Achtung: das AROS-Image hat /work als Sysroot eingebaut, daher /src
  docker run --rm -v "$PWD":/src -w /src amigadev/crosstools:x86_64-aros \
    x86_64-aros-gcc --sysroot=/opt/x86_64-aros -O2 -Wall -Wno-pointer-sign -Wno-format-truncation -o out/VerzeichnisOpus.aros-x86_64 src/vopus.c -lmui
fi
ls -l out
