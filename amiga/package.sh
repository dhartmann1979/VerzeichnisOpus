#!/bin/sh
# Packt die Amiga-Builds als LhA-Archive:  ./package.sh <version>
set -e
cd "$(dirname "$0")"
ver=${1:-0.1.0}
rm -rf stage && mkdir -p stage/m68k/VerzeichnisOpus stage/aros/VerzeichnisOpus
for d in m68k aros; do
  cp dist/Install-VerzeichnisOpus dist/LiesMich.txt stage/$d/VerzeichnisOpus/
done
cp out/VerzeichnisOpus.000 out/VerzeichnisOpus.68k stage/m68k/VerzeichnisOpus/
cp out/VerzeichnisOpus.aros-x86_64 stage/aros/VerzeichnisOpus/
docker run --rm -v "$PWD":/src -w /src/stage/m68k amigadev/crosstools:m68k-amigaos lha -ao5 ../../out/VerzeichnisOpus-$ver-AmigaOS-68k.lha VerzeichnisOpus
docker run --rm -v "$PWD":/src -w /src/stage/aros amigadev/crosstools:m68k-amigaos lha -ao5 ../../out/VerzeichnisOpus-$ver-AROS-x86_64.lha VerzeichnisOpus
rm -rf stage
ls -l out/*.lha
