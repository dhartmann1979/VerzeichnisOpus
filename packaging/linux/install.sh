#!/bin/sh
# Dateinacht – Installation für jede Linux-Distribution
#
#   curl -fsSL https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh | sh
#
# Optionen (nach „sh -s --“ bzw. direkt an das Skript):
#   --system        für alle Benutzer nach /opt (braucht sudo), sonst nach ~/.local
#   --default       danach als Standard-Dateimanager festlegen (ersetzt GNOME Dateien)
#   --version X.Y.Z bestimmte Version statt der neuesten
#   --file PFAD     vorhandenes Dateinacht-*-linux-x86_64.tar.gz verwenden
#   --uninstall     wieder entfernen (Standard-Dateimanager wird zurückgesetzt)
#
# Nutzt die native Paketverwaltung, wenn möglich (.deb auf Debian/Ubuntu,
# .rpm auf Fedora/openSUSE), sonst das portable Archiv.
set -eu

REPO="dhartmann1979/VerzeichnisOpus"
APPID="de.tafkardarso.Dateinacht"
SYSTEM=0; DEFAULT=0; VERSION=""; FILE=""; UNINSTALL=0; NATIVE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --system) SYSTEM=1 ;;
    --default) DEFAULT=1 ;;
    --version) VERSION="$2"; shift ;;
    --file) FILE="$2"; NATIVE=0; shift ;;
    --portable) NATIVE=0 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "Unbekannte Option: $1" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mFehler:\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
sudo_() { if [ "$(id -u)" = 0 ]; then "$@"; else sudo "$@"; fi; }

[ "$(uname -s)" = Linux ] || die "Dieses Skript ist für Linux. Andere Systeme: https://github.com/$REPO/releases"
[ "$(uname -m)" = x86_64 ] || die "Zurzeit gibt es Linux-Pakete nur für x86_64."

DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
if [ $SYSTEM = 1 ]; then PREFIX=/opt/dateinacht; BIN=/usr/local/bin; SHARE=/usr/local/share; RUN=sudo_
else PREFIX="$DATA/dateinacht"; BIN="$HOME/.local/bin"; SHARE="$DATA"; RUN=""; fi

set_default() {
  exe=$(command -v dateinacht || echo "$BIN/dateinacht")
  [ -x "$exe" ] || exe="$PREFIX/dateinacht"
  if have xdg-mime; then
    xdg-mime default "$APPID.desktop" inode/directory application/x-gnome-saved-search
  elif have gio; then
    gio mime inode/directory "$APPID.desktop" >/dev/null
  fi
  # „Im Ordner anzeigen“ (Firefox, Chrome, Downloads …) über D-Bus
  mkdir -p "$DATA/dbus-1/services"
  printf '[D-BUS Service]\nName=org.freedesktop.FileManager1\nExec="%s"\n' "$exe" \
    > "$DATA/dbus-1/services/org.freedesktop.FileManager1.service"
  say "Dateinacht ist jetzt Standard-Dateimanager (GNOME Dateien bleibt installiert)."
  say "Zurück zu GNOME Dateien: dateinacht --unset-default"
}

unset_default() {
  rm -f "$DATA/dbus-1/services/org.freedesktop.FileManager1.service"
  have xdg-mime || return 0
  cur=$(xdg-mime query default inode/directory 2>/dev/null || true)
  [ "$cur" = "$APPID.desktop" ] || return 0
  for fm in org.gnome.Nautilus.desktop nautilus.desktop org.kde.dolphin.desktop thunar.desktop nemo.desktop pcmanfm.desktop; do
    for d in /usr/share/applications /usr/local/share/applications /var/lib/flatpak/exports/share/applications; do
      if [ -e "$d/$fm" ]; then
        xdg-mime default "$fm" inode/directory application/x-gnome-saved-search
        say "Standard-Dateimanager wieder: $fm"; return 0
      fi
    done
  done
}

if [ $UNINSTALL = 1 ]; then
  unset_default
  if have dpkg && dpkg -s dateinacht >/dev/null 2>&1; then sudo_ apt-get remove -y dateinacht
  elif have rpm && rpm -q dateinacht >/dev/null 2>&1; then
    if have dnf; then sudo_ dnf remove -y dateinacht; elif have zypper; then sudo_ zypper -n rm dateinacht; else sudo_ rpm -e dateinacht; fi
  fi
  for p in "$DATA/dateinacht" /opt/dateinacht; do
    [ -d "$p" ] || continue
    if [ -w "$(dirname "$p")" ]; then rm -r "$p"; else sudo_ rm -r "$p"; fi
  done
  for f in "$HOME/.local/bin/dateinacht" /usr/local/bin/dateinacht \
           "$DATA/applications/$APPID.desktop" /usr/local/share/applications/$APPID.desktop \
           /usr/local/share/metainfo/$APPID.metainfo.xml; do
    [ -e "$f" ] || [ -L "$f" ] || continue
    if [ -w "$(dirname "$f")" ]; then rm -f "$f"; else sudo_ rm -f "$f"; fi
  done
  find "$DATA/icons/hicolor" /usr/local/share/icons/hicolor -name "$APPID*" 2>/dev/null | while read -r f; do
    if [ -w "$(dirname "$f")" ]; then rm -f "$f"; else sudo_ rm -f "$f"; fi
  done
  say "Dateinacht wurde entfernt. Ihre Einstellungen bleiben erhalten (~/.local/share/de.tafkardarso.dateinacht)."
  exit 0
fi

# ------------------------------------------------------------ Download
fetch() { # url ziel
  if have curl; then curl -fL --progress-bar -o "$2" "$1"; elif have wget; then wget -q --show-progress -O "$2" "$1"; else die "curl oder wget fehlt."; fi
}
if [ -z "$VERSION" ] && [ -z "$FILE" ]; then
  say "Suche neueste Version …"
  api="https://api.github.com/repos/$REPO/releases/latest"
  json=$( (have curl && curl -fsSL "$api") || (have wget && wget -qO- "$api") || true)
  VERSION=$(printf '%s' "$json" | sed -n 's/.*"tag_name": *"v\{0,1\}\([^"]*\)".*/\1/p' | head -1)
  [ -n "$VERSION" ] || die "Konnte die neueste Version nicht ermitteln. Bitte --version angeben."
fi
base="https://github.com/$REPO/releases/download/v$VERSION"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# ------------------------------------------------- Native Pakete zuerst
if [ $NATIVE = 1 ] && [ $SYSTEM = 1 -o "$(id -u)" = 0 -o -n "$(command -v sudo)" ]; then
  if have apt-get && have dpkg; then
    say "Installiere .deb (Debian/Ubuntu/Mint) …"
    fetch "$base/dateinacht_${VERSION}_amd64.deb" "$tmp/vo.deb"
    sudo_ apt-get install -y "$tmp/vo.deb"
    [ $DEFAULT = 1 ] && set_default
    say "Fertig. Start: Anwendungsmenü › Dateinacht oder „dateinacht“."
    exit 0
  fi
  if have rpm && { have dnf || have zypper; }; then
    say "Installiere .rpm (Fedora/openSUSE) …"
    fetch "$base/dateinacht-${VERSION}-1.x86_64.rpm" "$tmp/vo.rpm"
    if have dnf; then sudo_ dnf install -y "$tmp/vo.rpm"; else sudo_ zypper -n in --allow-unsigned-rpm "$tmp/vo.rpm"; fi
    [ $DEFAULT = 1 ] && set_default
    say "Fertig. Start: Anwendungsmenü › Dateinacht oder „dateinacht“."
    exit 0
  fi
fi

# ------------------------------------------------------ Portables Archiv
if [ -z "$FILE" ]; then
  say "Lade Dateinacht $VERSION …"
  FILE="$tmp/vo.tar.gz"
  fetch "$base/Dateinacht-$VERSION-linux-x86_64.tar.gz" "$FILE"
  if fetch "$base/SHA256SUMS" "$tmp/SHA256SUMS" 2>/dev/null && have sha256sum; then
    want=$(grep " \*\{0,1\}Dateinacht-.*linux-x86_64.tar.gz" "$tmp/SHA256SUMS" | cut -d' ' -f1)
    got=$(sha256sum "$FILE" | cut -d' ' -f1)
    [ -z "$want" ] || [ "$want" = "$got" ] || die "Prüfsumme stimmt nicht – Download beschädigt?"
    say "Prüfsumme in Ordnung."
  fi
fi
# Bis 0.4 hieß die App VerzeichnisOpus: alte portable Installation ablösen.
# Einstellungen übernimmt Dateinacht beim ersten Start selbst.
OLDID=de.verzeichnisopus.VerzeichnisOpus
WAS_DEFAULT=0
if have xdg-mime && [ "$(xdg-mime query default inode/directory 2>/dev/null || true)" = "$OLDID.desktop" ]; then WAS_DEFAULT=1; fi
if [ $SYSTEM = 1 ]; then OLD=/opt/verzeichnisopus; else OLD="$DATA/verzeichnisopus"; fi
if [ -f "$OLD/verzeichnis_opus" ] && [ ! -L "$OLD/verzeichnis_opus" ]; then
  say "Entferne den Vorgänger VerzeichnisOpus aus $OLD …"
  $RUN rm -rf "${OLD:?}"
  $RUN rm -f "$BIN/verzeichnisopus" "$SHARE/applications/$OLDID.desktop" "$SHARE/metainfo/$OLDID.metainfo.xml"
  find "$SHARE/icons/hicolor" -name "$OLDID*" 2>/dev/null | while read -r f; do $RUN rm -f "$f"; done
fi
say "Installiere nach $PREFIX …"
$RUN mkdir -p "$PREFIX" "$BIN" "$SHARE/applications" "$SHARE/metainfo"
$RUN rm -rf "$PREFIX.new"; $RUN mkdir -p "$PREFIX.new"
$RUN tar -xzf "$FILE" -C "$PREFIX.new" --strip-components=1
$RUN rm -rf "$PREFIX"; $RUN mv "$PREFIX.new" "$PREFIX"
$RUN ln -sf "$PREFIX/dateinacht" "$BIN/dateinacht"

# Symbole und Starter aus dem Paket
icons="$PREFIX/data/flutter_assets/assets/icon/hicolor"
for s in 48 128 256 512; do
  $RUN mkdir -p "$SHARE/icons/hicolor/${s}x$s/apps"
  $RUN cp "$icons/$s.png" "$SHARE/icons/hicolor/${s}x$s/apps/$APPID.png"
done
$RUN mkdir -p "$SHARE/icons/hicolor/scalable/apps" "$SHARE/icons/hicolor/symbolic/apps"
$RUN cp "$icons/scalable.svg" "$SHARE/icons/hicolor/scalable/apps/$APPID.svg"
$RUN cp "$icons/symbolic.svg" "$SHARE/icons/hicolor/symbolic/apps/$APPID-symbolic.svg"
cat > "$tmp/app.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Dateinacht
GenericName=Dateimanager
GenericName[en]=File Manager
Comment=Moderner Datei-Explorer mit Tabs, Netzwerk- und Cloud-Laufwerken
Comment[en]=Modern file explorer with tabs, network and cloud drives
Exec="$PREFIX/dateinacht" %U
TryExec=$PREFIX/dateinacht
Icon=$APPID
Terminal=false
StartupNotify=true
StartupWMClass=$APPID
Categories=System;FileTools;FileManager;GTK;
MimeType=inode/directory;application/x-gnome-saved-search;x-scheme-handler/smb;x-scheme-handler/sftp;
Keywords=files;dateien;explorer;finder;network;netzwerk;nas;cloud;
Actions=new-window;network;

[Desktop Action new-window]
Name=Neues Fenster
Name[en]=New Window
Exec="$PREFIX/dateinacht"

[Desktop Action network]
Name=Netzwerk durchsuchen
Name[en]=Browse Network
Exec="$PREFIX/dateinacht" --open network
EOF
$RUN cp "$tmp/app.desktop" "$SHARE/applications/$APPID.desktop"
[ -f "$PREFIX/data/flutter_assets/assets/$APPID.metainfo.xml" ] && \
  $RUN cp "$PREFIX/data/flutter_assets/assets/$APPID.metainfo.xml" "$SHARE/metainfo/" || true
have update-desktop-database && $RUN update-desktop-database -q "$SHARE/applications" 2>/dev/null || true

[ $DEFAULT = 1 ] || [ $WAS_DEFAULT = 1 ] && set_default
case ":$PATH:" in *":$BIN:"*) ;; *) say "Hinweis: $BIN ist nicht im PATH – Start über das Anwendungsmenü klappt trotzdem." ;; esac
say "Fertig. Start: Anwendungsmenü › Dateinacht oder „dateinacht“."
[ $DEFAULT = 1 ] || [ $WAS_DEFAULT = 1 ] || say "Als Standard-Dateimanager (statt GNOME Dateien): dateinacht --set-default"
