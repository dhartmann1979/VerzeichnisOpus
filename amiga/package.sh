#!/bin/sh
# Packt die Amiga-Builds als LhA-Archive:  ./package.sh <version>
set -e
cd "$(dirname "$0")"
ver=${1:-0.1.0}
rm -rf stage && mkdir -p stage/m68k/Dateinacht stage/aros/Dateinacht
for d in m68k aros; do
  cp dist/Install-Dateinacht dist/LiesMich.txt stage/$d/Dateinacht/
done
cp out/Dateinacht.000 out/Dateinacht.68k stage/m68k/Dateinacht/
cp out/Dateinacht.aros-x86_64 stage/aros/Dateinacht/
docker run --rm -v "$PWD":/src -w /src/stage/m68k amigadev/crosstools:m68k-amigaos lha -ao5 ../../out/Dateinacht-$ver-AmigaOS-68k.lha Dateinacht
docker run --rm -v "$PWD":/src -w /src/stage/aros amigadev/crosstools:m68k-amigaos lha -ao5 ../../out/Dateinacht-$ver-AROS-x86_64.lha Dateinacht
rm -rf stage
ls -l out/*.lha
