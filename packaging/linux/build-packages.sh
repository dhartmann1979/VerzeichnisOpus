#!/bin/bash
# Erzeugt tar.gz, .deb und AppImage aus dem Flutter-Linux-Bundle.
#   packaging/linux/build-packages.sh <version> <ausgabeverzeichnis>
set -euo pipefail
ver=$1; out=$(realpath -m "$2"); mkdir -p "$out"
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd)
bundle="$root/app/build/linux/x64/release/bundle"
work=$(mktemp -d)

# 1) Portables Archiv
cp -r "$bundle" "$work/VerzeichnisOpus"
tar -C "$work" -czf "$out/VerzeichnisOpus-$ver-linux-x86_64.tar.gz" VerzeichnisOpus

# 2) Debian-Paket
deb="$work/deb"
mkdir -p "$deb/DEBIAN" "$deb/opt/verzeichnisopus" "$deb/usr/bin" "$deb/usr/share/applications" "$deb/usr/share/icons/hicolor/256x256/apps"
cp -r "$bundle/." "$deb/opt/verzeichnisopus/"
ln -s /opt/verzeichnisopus/verzeichnis_opus "$deb/usr/bin/verzeichnisopus"
cp "$here/verzeichnisopus.desktop" "$deb/usr/share/applications/"
cp "$root/app/assets/icon/icon_256.png" "$deb/usr/share/icons/hicolor/256x256/apps/verzeichnisopus.png"
cat > "$deb/DEBIAN/control" <<CTRL
Package: verzeichnisopus
Version: $ver
Section: utils
Priority: optional
Architecture: amd64
Depends: libgtk-3-0 | libgtk-3-0t64, libglib2.0-0 | libglib2.0-0t64
Maintainer: VerzeichnisOpus-Projekt <noreply@github.com>
Homepage: https://github.com/dhartmann1979/VerzeichnisOpus
Description: Zwei-Listen-Dateimanager im Geiste von Directory Opus
 Dateimanager mit Quell- und Zielliste, frei belegbaren Buttonbaenken,
 Vorlagen und Themes von Workbench 1.3 bis Neon Synthwave.
CTRL
dpkg-deb --root-owner-group --build "$deb" "$out/verzeichnisopus_${ver}_amd64.deb"

# 3) AppImage
appdir="$work/VerzeichnisOpus.AppDir"
mkdir -p "$appdir/usr/bin"
cp -r "$bundle/." "$appdir/usr/bin/"
cp "$here/verzeichnisopus.desktop" "$appdir/verzeichnisopus.desktop"
sed -i 's/^Exec=.*/Exec=verzeichnis_opus %F/' "$appdir/verzeichnisopus.desktop"
cp "$root/app/assets/icon/icon_256.png" "$appdir/verzeichnisopus.png"
cat > "$appdir/AppRun" <<'RUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/verzeichnis_opus" "$@"
RUN
chmod +x "$appdir/AppRun"
tool="${APPIMAGETOOL:-$work/appimagetool}"
if [ ! -x "$tool" ]; then
  curl -fsSL -o "$tool" https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
  chmod +x "$tool"
fi
ARCH=x86_64 "$tool" --appimage-extract-and-run "$appdir" "$out/VerzeichnisOpus-$ver-x86_64.AppImage"
rm -rf "$work"
ls -l "$out"
