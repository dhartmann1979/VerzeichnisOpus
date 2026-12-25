#!/bin/bash
# Erzeugt tar.gz, .deb, .rpm, Arch-Paket-Rezept (PKGBUILD), AppImage und
# den Installer install.sh aus dem Flutter-Linux-Bundle.
#   packaging/linux/build-packages.sh <version> <ausgabeverzeichnis>
set -euo pipefail
ver=$1; out=$(realpath -m "$2"); mkdir -p "$out"
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd)
bundle="$root/app/build/linux/x64/release/bundle"
work=$(mktemp -d)

# 1) Portables Archiv
cp -r "$bundle" "$work/Dateinacht"
tar -C "$work" -czf "$out/Dateinacht-$ver-linux-x86_64.tar.gz" Dateinacht

# 2) Debian-Paket
deb="$work/deb"
appid=de.tafkardarso.Dateinacht
# Symbole in allen Größen (hicolor) unter der App-ID installieren
install_icons() {
  local dest=$1
  for d in "$here"/icons/hicolor/*/apps; do
    size=$(basename "$(dirname "$d")")
    mkdir -p "$dest/usr/share/icons/hicolor/$size/apps"
    for f in "$d"/*; do
      ext="${f##*.}"
      case "$f" in
        *-symbolic.svg) cp "$f" "$dest/usr/share/icons/hicolor/$size/apps/$appid-symbolic.svg" ;;
        *) cp "$f" "$dest/usr/share/icons/hicolor/$size/apps/$appid.$ext" ;;
      esac
    done
  done
}
mkdir -p "$deb/DEBIAN" "$deb/opt/dateinacht" "$deb/usr/bin" "$deb/usr/share/applications" "$deb/usr/share/metainfo"
cp -r "$bundle/." "$deb/opt/dateinacht/"
ln -s /opt/dateinacht/dateinacht "$deb/usr/bin/dateinacht"
# Bis 0.4 hieß die App VerzeichnisOpus. Deren Updater startet nach dem
# Einspielen den alten Pfad, dieser Verweis führt ihn zur neuen App.
mkdir -p "$deb/opt/verzeichnisopus"
ln -s /opt/dateinacht/dateinacht "$deb/opt/verzeichnisopus/verzeichnis_opus"
cp "$here/$appid.desktop" "$deb/usr/share/applications/"
cp "$here/$appid.metainfo.xml" "$deb/usr/share/metainfo/"
install_icons "$deb"
cat > "$deb/DEBIAN/postinst" <<'POST'
#!/bin/sh
set -e
command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
exit 0
POST
chmod 755 "$deb/DEBIAN/postinst"
cat > "$deb/DEBIAN/control" <<CTRL
Package: dateinacht
Version: $ver
Section: utils
Priority: optional
Architecture: amd64
Provides: verzeichnisopus
Conflicts: verzeichnisopus
Replaces: verzeichnisopus
Depends: libgtk-3-0 | libgtk-3-0t64, libglib2.0-0 | libglib2.0-0t64
Recommends: gvfs-backends, gvfs-fuse, udisks2, smbclient, xdg-utils
Maintainer: Dateinacht-Projekt <noreply@github.com>
Homepage: https://github.com/dhartmann1979/VerzeichnisOpus
Description: Moderner Dateimanager mit Tabs, Netzwerk und Cloud
 Datei-Explorer mit Tabs, Seitenleiste, Symbolleiste, Listen- und
 Kachelansicht, Netzwerk-Scanner (NAS, Arbeitsgruppen, Domaenen),
 SMB/SFTP/FTP/WebDAV/NFS, OneDrive und Google Drive sowie frei
 belegbaren QuickButtons und dem klassischen Zwei-Listen-Layout.
CTRL
dpkg-deb --root-owner-group --build "$deb" "$out/dateinacht_${ver}_amd64.deb"

# 3) RPM (Fedora, openSUSE, RHEL …)
if command -v rpmbuild >/dev/null; then
  rpmtop="$work/rpm"
  mkdir -p "$rpmtop"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
  rver=$(printf '%s' "$ver" | tr '-' '~')
  cat > "$rpmtop/SPECS/dateinacht.spec" <<SPEC
Name:           dateinacht
Version:        $rver
Release:        1
Summary:        Moderner Dateimanager mit Tabs, Netzwerk und Cloud
License:        MIT
URL:            https://github.com/dhartmann1979/VerzeichnisOpus
BuildArch:      x86_64
Obsoletes:      verzeichnisopus < $rver
Provides:       verzeichnisopus = $rver
AutoReqProv:    no
Requires:       gtk3, glib2
Recommends:     gvfs, gvfs-fuse, gvfs-smb, udisks2, samba-client, xdg-utils

%description
Datei-Explorer mit Tabs, Seitenleiste, Symbolleiste, Listen- und
Kachelansicht, Netzwerk-Scanner (NAS, Arbeitsgruppen, Domaenen),
SMB/SFTP/FTP/WebDAV/NFS, GNOME-Online-Konten (GVfs), OneDrive und
Google Drive sowie frei belegbaren QuickButtons und dem klassischen
Zwei-Listen-Layout. Kann GNOME Dateien als Standard-Dateimanager ersetzen.

%install
mkdir -p %{buildroot}
cp -a $deb/opt $deb/usr %{buildroot}/

%post
update-desktop-database -q /usr/share/applications >/dev/null 2>&1 || :
gtk-update-icon-cache -q -t /usr/share/icons/hicolor >/dev/null 2>&1 || :

%postun
update-desktop-database -q /usr/share/applications >/dev/null 2>&1 || :

%files
/opt/dateinacht
/opt/verzeichnisopus
/usr/bin/dateinacht
/usr/share/applications/$appid.desktop
/usr/share/metainfo/$appid.metainfo.xml
/usr/share/icons/hicolor/*/apps/$appid*
SPEC
  rpmbuild --quiet --define "_topdir $rpmtop" --define "_build_id_links none" \
    --define "__strip /bin/true" --define "debug_package %{nil}" \
    -bb "$rpmtop/SPECS/dateinacht.spec"
  cp "$rpmtop"/RPMS/x86_64/*.rpm "$out/dateinacht-${ver}-1.x86_64.rpm"
else
  echo "::warning::rpmbuild fehlt – kein .rpm gebaut."
fi

# 4) Arch Linux / Manjaro: PKGBUILD auf Basis des Release-Archivs
sha=$(sha256sum "$out/Dateinacht-$ver-linux-x86_64.tar.gz" | cut -d' ' -f1)
sed -e "s/@VERSION@/$(printf '%s' "$ver" | tr '-' '_')/" -e "s/@TAG@/$ver/" -e "s/@SHA256@/$sha/" \
  "$here/PKGBUILD.in" | awk -v f="$here/$appid.desktop" '$0 == "@DESKTOP@" { while ((getline l < f) > 0) print l; next } { print }' > "$out/PKGBUILD"

# 5) Installer-Skript (curl … | sh)
install -m 755 "$here/install.sh" "$out/install.sh"

# 6) AppImage
appdir="$work/Dateinacht.AppDir"
mkdir -p "$appdir/usr/bin"
cp -r "$bundle/." "$appdir/usr/bin/"
cp "$here/$appid.desktop" "$appdir/$appid.desktop"
sed -i 's/^Exec=dateinacht/Exec=dateinacht/' "$appdir/$appid.desktop"
mkdir -p "$appdir/usr/share/applications"
cp "$appdir/$appid.desktop" "$appdir/usr/share/applications/$appid.desktop"
install_icons "$appdir"
mkdir -p "$appdir/usr/share/metainfo"
cp "$here/$appid.metainfo.xml" "$appdir/usr/share/metainfo/$appid.appdata.xml"
cp "$here/icons/hicolor/256x256/apps/dateinacht.png" "$appdir/$appid.png"
cat > "$appdir/AppRun" <<'RUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/dateinacht" "$@"
RUN
chmod +x "$appdir/AppRun"
tool="${APPIMAGETOOL:-$work/appimagetool}"
if [ ! -x "$tool" ]; then
  curl -fsSL -o "$tool" https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
  chmod +x "$tool"
fi
ARCH=x86_64 "$tool" --appimage-extract-and-run "$appdir" "$out/Dateinacht-$ver-x86_64.AppImage"

# 7) Übergang: Der Updater von VerzeichnisOpus 0.4 sucht die alten Namen.
#    Kann entfallen, sobald niemand mehr 0.4 nutzt.
cp "$out/dateinacht_${ver}_amd64.deb" "$out/verzeichnisopus_${ver}_amd64.deb"
[ ! -f "$out/dateinacht-${ver}-1.x86_64.rpm" ] || cp "$out/dateinacht-${ver}-1.x86_64.rpm" "$out/verzeichnisopus-${ver}-1.x86_64.rpm"
cp "$out/Dateinacht-$ver-x86_64.AppImage" "$out/VerzeichnisOpus-$ver-x86_64.AppImage"
ln -s dateinacht "$work/Dateinacht/verzeichnis_opus"
tar -C "$work" -czf "$out/VerzeichnisOpus-$ver-linux-x86_64.tar.gz" Dateinacht

rm -rf "$work"
ls -l "$out"
