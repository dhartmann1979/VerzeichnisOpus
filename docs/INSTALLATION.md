# Installation

Alle Pakete finden Sie unter [Releases](https://github.com/dhartmann1979/VerzeichnisOpus/releases). Jedes Paket bringt alles mit, was es braucht – Flutter-Engine, Dart-Laufzeit und unter Windows die Visual-C++-Runtime. Es muss nichts zusätzlich installiert werden.

## Windows 10 und 11 (64 Bit)

**Installer:** `VerzeichnisOpus-<Version>-windows-x64-Setup.exe` starten. Der Assistent fragt nach Sprache, Zielordner und den Komponenten:

| Komponente | Wirkung |
|---|---|
| Programm | VerzeichnisOpus mit allen Laufzeitbibliotheken (Pflicht) |
| Startmenü / Desktop-Verknüpfung | wie gewohnt |
| Explorer-Kontextmenü | *„Mit VerzeichnisOpus öffnen“* bei Ordnern, Laufwerken und im Ordnerhintergrund |
| Als Standard für Ordner (optional) | Ein Doppelklick auf einen Ordner öffnet VerzeichnisOpus statt des Explorers (nur für Ihren Benutzer, jederzeit rückgängig) |

Deinstallieren über *Einstellungen › Apps* oder das Startmenü. Dabei werden alle Kontextmenü- und Standard-Einträge wieder entfernt.

**Portabel:** `…-windows-x64-portable.zip` entpacken und `verzeichnis_opus.exe` starten. Für komplett portablen Betrieb eine Verknüpfung mit `--config-dir .\config` anlegen.

Meldet SmartScreen „Der Computer wurde durch Windows geschützt“, klicken Sie auf *Weitere Informationen › Trotzdem ausführen*.

## Linux

| Paket | Installation |
|---|---|
| **AppImage** | `chmod +x VerzeichnisOpus-*.AppImage && ./VerzeichnisOpus-*.AppImage` |
| **Debian, Ubuntu, Mint** | `sudo apt install ./verzeichnisopus_<Version>_amd64.deb` – danach im Anwendungsmenü unter *Zubehör/Systemwerkzeuge* oder per `verzeichnisopus` |
| **tar.gz** | entpacken und `VerzeichnisOpus/verzeichnis_opus` starten |

AppImage und tar.gz tragen sich beim ersten Start selbst ins Anwendungsmenü ein (`~/.local/share/applications`, Symbole unter `~/.local/share/icons`), damit GNOME das richtige Symbol im Dock zeigt.

Benötigt GTK 3 (auf jedem Desktop-Linux vorhanden). Für Netzwerkfreigaben, Wechseldatenträger und den Papierkorb nutzt VerzeichnisOpus dieselben Dienste wie GNOME Files (Nautilus):

| Distribution | Empfohlene Pakete |
|---|---|
| Debian, Ubuntu, Mint | `gvfs-backends gvfs-fuse udisks2 smbclient xdg-utils` (das .deb empfiehlt sie automatisch) |
| Fedora | `gvfs-smb gvfs-fuse gvfs-nfs udisks2 samba-client` |
| Arch | `gvfs-smb gvfs-nfs udisks2 smbclient` |
| openSUSE | `gvfs-backends gvfs-fuse udisks2 samba-client` |

Auf einem normalen GNOME-Desktop ist das meist schon alles installiert.

**Als Standard-Dateimanager festlegen:** *Einstellungen › System-Integration › Übernehmen* oder im Terminal:

```bash
xdg-mime default de.verzeichnisopus.VerzeichnisOpus.desktop inode/directory
```

Zurück zu Nautilus: `xdg-mime default org.gnome.Nautilus.desktop inode/directory`. Das .deb und das AppImage (über *Desktop-Integration*) bringen Icons in allen Größen, das symbolische Icon und AppStream-Metadaten für GNOME Software mit.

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
