# Entwicklung

## Aufbau

```
app/                 Flutter-App für Windows, Linux, macOS, Android, iOS
  lib/models/        Konfiguration, Buttons, Befehle, Vorlagen, Themes
  lib/services/      fs.dart (lokal), vfs.dart (virtuelle Pfade: Netzwerk, Cloud),
                     system.dart (Desktop-Integration, Papierkorb, Akzentfarbe),
                     devices.dart (Laufwerke), network.dart (Scanner, Mounts),
                     cloud.dart (OneDrive, Google Drive), executor.dart (Befehle)
  lib/state/         Zustand der Listen, Tabs (pane.dart) und der App
  lib/ui/modern/     modernes Layout: shell, sidebar, file_view, network_view,
                     connect_dialogs, actions, widgets
  lib/ui/            klassisches Layout, Buttonbank, Editor, Einstellungen, Betrachter
  linux/runner/      GTK-Runner mit eigener Titelleiste und D-Bus FileManager1
branding/            Logo-Set, Banner, Favicons, App-Icons (build.py), Symbolsatz (iconset/)
amiga/               Nativer Port für AmigaOS 68k und AROS (C, MUI/Zune)
  src/dateinacht.c   das komplette Programm
  build.sh           Cross-Compile in Docker (amigadev/crosstools)
  package.sh         LhA-Archive mit Installer-Skript
packaging/           Linux-Pakete, NSIS-Installer, Signatur-Skripte
tools/               Icons erzeugen, Screenshots für das Handbuch markieren
docs/                Handbuch, Installation, Netzwerk, Cloud, Signierung (auch Website)
mkdocs.yml           Doku-Website (GitHub Pages)
.github/workflows/   CI (jeder Push) und Release (jeder Tag v*)
```

Alle Plattformen teilen dieselben **Befehls-IDs** (`copy`, `move`, `shell` …). Eine Buttonbank ist damit überall gleich beschreibbar.

## Flutter-App bauen

Benötigt Flutter 3.50 (stable).

```bash
cd app
flutter pub get
flutter test
flutter run -d linux        # oder windows, macos, android, ios
flutter build linux --release
```

Linux braucht `libgtk-3-dev`, `ninja-build`, `clang` und `cmake`.

Eigene Themes ergänzen Sie in `lib/models/themes.dart`, neue Befehle in `lib/models/commands.dart` (Metadaten) und `lib/services/executor.dart` (Ausführung), neue Vorlagen in `lib/models/templates.dart`. Texte stehen zweisprachig in `lib/i18n.dart`.

### Symbole und Design

Die Oberfläche verwendet `NightIcon` statt `Icon`. Im Tafkardarso-Design zeichnet es das Symbol aus `lib/ui/icon_set.dart`, in den anderen Darstellungen das Material-Symbol. Neue Zuordnungen kommen in `edgyNames` (`lib/ui/night_icon.dart`), Farben und Formen in `Themes.tafkardarso()`. `tools/iconset.py` exportiert den Satz als SVG nach `branding/iconset/`.

### Kennungen

App-ID `de.tafkardarso.Dateinacht` (Linux) bzw. `de.tafkardarso.dateinacht` (Android, iOS, macOS), Paket und Programmdatei `dateinacht`. Umgebungsvariablen beginnen aus Gründen der Kompatibilität weiter mit `VO_`.

## Amiga-Port bauen

Benötigt Docker.

```bash
amiga/build.sh          # AmigaOS 68000, 68020+ und AROS x86_64
amiga/package.sh 0.1.0  # LhA-Archive nach amiga/out/
```

Verwendet werden `m68k-amigaos-gcc` (bebbo/AmigaDev, mit NDK und MUI-SDK) und `x86_64-aros-gcc`.

## Linux-Integration

Der GTK-Runner (`app/linux/runner/my_application.cc`) setzt die App-ID `de.tafkardarso.Dateinacht`, zeichnet die Titelleiste selbst (abschaltbar mit `VO_SYSTEM_TITLEBAR=1`) und bietet über den Method-Channel `dateinacht/window` Ziehen, Maximieren, Minimieren, Schließen und das Fenstermenü an. Außerdem übernimmt er den D-Bus-Namen `org.freedesktop.FileManager1` (`ShowFolders`, `ShowItems`, `ShowItemProperties`) und meldet Aufrufe per `open` an Dart.

## Testnetz für den Netzwerkscanner

Für Screenshots und Tests lässt sich ein kleines Netz mit Docker nachbauen. Ein Samba-Image (Debian + `samba`, Konfiguration per Umgebungsvariablen) startet mehrmals mit unterschiedlichen Rollen:

| Container | Rolle | Dienste |
|---|---|---|
| `nas` | NAS-KELLER, Arbeitsgruppe HEIMNETZ, Freigaben Fotos, Musik, Filme, Backup (mit Passwort), home | SMB, NetBIOS, Ports 5000/5001/2049 als NAS-Merkmale |
| `buero` | BUERO-PC | SMB, Ports 3389/135 (Windows-Merkmale) |
| `dc01` | Arbeitsgruppe FIRMA mit `domain logons = yes` | SMB, Ports 88/389/53 (Domänencontroller) |
| `pi` | Linux-Server | Ports 22/21/80 |
| `drucker` | Drucker | Ports 631/9100/80 |

Die zusätzlichen Ports genügen einfache `socat`- oder `nc -lk`-Listener. Danach findet `NetworkService.scan()` alle Geräte im Docker-Netz (`172.17.0.0/24`). Unter Linux braucht das Einbinden `gvfsd` und `gvfsd-fuse` in einer D-Bus-Sitzung (`dbus-run-session`).

## Handbuch-Screenshots

Die Linux-Version lässt sich per Kommandozeile in jeden Zustand bringen (Pfad, `--tab`, `--dual`, `--grid`, `--appearance`, `--accent`, `--layout`, `--search`, `--open network|connect|cloud|settings`, im klassischen Layout `--left`, `--right`, `--theme`, `--select`). Mit `VO_WINDOW_SIZE=420x860` wird das Fenster handygroß. Aufgenommen wird unter Xvfb mit `import -window root`, danach markiert `tools/annotate2.py` (modernes Layout) bzw. `tools/annotate.py` (klassisch) die Bilder mit nummerierten Rahmen. Das PDF entsteht mit `tools/build-handbook.sh` (Pandoc + Chrome headless), die Website mit `mkdocs build`.

## Release

```bash
git tag v0.2.0 && git push origin v0.2.0
```

Alternativ startet *Actions › Release › Run workflow* mit einer Versionsnummer dasselbe. Der Workflow `release.yml` baut alle Plattformen, signiert unter Linux (siehe [SIGNIERUNG.md](SIGNIERUNG.md)) und veröffentlicht das Release mit den Notizen aus `CHANGELOG.md`.
