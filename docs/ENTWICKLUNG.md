# Entwicklung

## Aufbau

```
app/                 Flutter-App für Windows, Linux, macOS, Android, iOS
  lib/models/        Konfiguration, Buttons, Befehle, Vorlagen, Themes
  lib/services/      Dateisystem (fs.dart) und Befehlsausführung (executor.dart)
  lib/state/         Zustand der Listen und der App (ChangeNotifier)
  lib/ui/            Hauptfenster, Listen, Buttonbank, Editor, Einstellungen, Betrachter, Effekte
amiga/               Nativer Port für AmigaOS 68k und AROS (C, MUI/Zune)
  src/vopus.c        das komplette Programm
  build.sh           Cross-Compile in Docker (amigadev/crosstools)
  package.sh         LhA-Archive mit Installer-Skript
packaging/           Linux-Pakete, NSIS-Installer, Signatur-Skripte
tools/               Icons erzeugen, Screenshots für das Handbuch markieren
docs/                Handbuch, Installation, Signierung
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

## Amiga-Port bauen

Benötigt Docker.

```bash
amiga/build.sh          # AmigaOS 68000, 68020+ und AROS x86_64
amiga/package.sh 0.1.0  # LhA-Archive nach amiga/out/
```

Verwendet werden `m68k-amigaos-gcc` (bebbo/AmigaDev, mit NDK und MUI-SDK) und `x86_64-aros-gcc`.

## Handbuch-Screenshots

Die Linux-Version lässt sich per Kommandozeile in jeden Zustand bringen (`--left`, `--right`, `--theme`, `--select`, `--open`), das Fenster lässt sich mit `VO_WINDOW_SIZE=430x860` auf Handy-Größe stellen. Unter Xvfb aufgenommene Bilder markiert `tools/annotate.py` mit nummerierten Rahmen. Das PDF entsteht mit `tools/build-handbook.sh` (Pandoc + Chrome headless).

## Release

```bash
git tag v0.1.0 && git push origin v0.1.0
```

Der Workflow `release.yml` baut alle Plattformen, signiert unter Linux (siehe [SIGNIERUNG.md](SIGNIERUNG.md)) und veröffentlicht das Release mit den Notizen aus `CHANGELOG.md`.
