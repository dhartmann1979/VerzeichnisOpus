# Installation

Alle Pakete finden Sie unter [Releases](https://github.com/dhartmann1979/VerzeichnisOpus/releases). Jedes Paket bringt alles mit, was es braucht – Flutter-Engine, Dart-Laufzeit und unter Windows die Visual-C++-Runtime. Es muss nichts zusätzlich installiert werden.

## Windows 10 und 11 (64 Bit)

**Installer:** `VerzeichnisOpus-<Version>-windows-x64-Setup.exe` starten. Der Assistent fragt nach Sprache, Zielordner und ob eine Desktop-Verknüpfung angelegt werden soll. Deinstallieren über *Einstellungen › Apps* oder das Startmenü.

**Portabel:** `…-windows-x64-portable.zip` entpacken und `verzeichnis_opus.exe` starten. Für komplett portablen Betrieb eine Verknüpfung mit `--config-dir .\config` anlegen.

Meldet SmartScreen „Der Computer wurde durch Windows geschützt“, klicken Sie auf *Weitere Informationen › Trotzdem ausführen*.

## Linux

| Paket | Installation |
|---|---|
| **AppImage** | `chmod +x VerzeichnisOpus-*.AppImage && ./VerzeichnisOpus-*.AppImage` |
| **Debian, Ubuntu, Mint** | `sudo apt install ./verzeichnisopus_<Version>_amd64.deb` – danach im Anwendungsmenü unter *Zubehör/Systemwerkzeuge* oder per `verzeichnisopus` |
| **tar.gz** | entpacken und `VerzeichnisOpus/verzeichnis_opus` starten |

Benötigt GTK 3 (auf jedem Desktop-Linux vorhanden).

## macOS 12 und neuer

`…-macos.dmg` öffnen und *VerzeichnisOpus* auf *Programme* ziehen. Die App läuft nativ auf Intel und Apple Silicon. Ist das Release nicht notarisiert, beim ersten Start Rechtsklick › *Öffnen*.

Damit VerzeichnisOpus auf alle Ordner zugreifen darf, unter *Systemeinstellungen › Datenschutz & Sicherheit › Festplattenvollzugriff* VerzeichnisOpus hinzufügen (optional).

## Android 7 und neuer

1. `…-android-universal.apk` auf das Gerät laden (oder die passende Datei für Ihre Architektur, meist `arm64-v8a`).
2. Installation aus unbekannten Quellen für Browser bzw. Dateimanager erlauben.
3. Beim ersten Start *Zugriff auf alle Dateien* erlauben.

## iPhone und iPad (iOS 15 und neuer)

Apple erlaubt die Installation außerhalb des App Store nur mit einer Signatur. Ist das IPA unsigniert, installieren Sie es mit [AltStore](https://altstore.io) oder Sideloadly mit Ihrer eigenen Apple-ID. Wer selbst ein Apple-Developer-Konto hat, hinterlegt die Zertifikate wie in [SIGNIERUNG.md](SIGNIERUNG.md) beschrieben – dann baut der Release-Workflow ein fertig signiertes IPA.

## AmigaOS 3.x (68k)

Voraussetzung: MUI 3.8 oder neuer.

```
lha x VerzeichnisOpus-<Version>-AmigaOS-68k.lha RAM:
cd RAM:VerzeichnisOpus
Installer Install-VerzeichnisOpus
```

`VerzeichnisOpus.000` ist für 68000/68010 (A500, A600, A2000), `VerzeichnisOpus.68k` für 68020 und höher.

## AROS x86_64

```
lha x VerzeichnisOpus-<Version>-AROS-x86_64.lha RAM:
cd RAM:VerzeichnisOpus
Installer Install-VerzeichnisOpus
```

Zune (MUI-kompatibel) ist in AROS enthalten. Auf AROS 68k (z. B. ApolloOS) verwenden Sie das AmigaOS-68k-Archiv.
