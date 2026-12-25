# Installation

Alle Pakete finden Sie unter [Releases](https://github.com/dhartmann1979/VerzeichnisOpus/releases). Jedes Paket bringt alles mit, was es braucht – Flutter-Engine, Dart-Laufzeit und unter Windows die Visual-C++-Runtime. Es muss nichts zusätzlich installiert werden.

> **Sie haben VerzeichnisOpus 0.4 installiert?** Dateinacht ersetzt es, siehe [Umstieg von VerzeichnisOpus](Handbuch.md#umstieg-von-verzeichnisopus). Nur auf Android und iOS bleibt die alte App daneben stehen und muss von Hand gelöscht werden.

## Windows 10 und 11 (64 Bit)

**Installer:** `Dateinacht-<Version>-windows-x64-Setup.exe` starten. Der Assistent fragt nach Sprache, Zielordner und den Komponenten:

| Komponente | Wirkung |
|---|---|
| Programm | Dateinacht mit allen Laufzeitbibliotheken (Pflicht) |
| Startmenü / Desktop-Verknüpfung | wie gewohnt |
| Explorer-Kontextmenü | *„Mit Dateinacht öffnen“* bei Ordnern, Laufwerken und im Ordnerhintergrund |
| Als Standard für Ordner (optional) | Ein Doppelklick auf einen Ordner öffnet Dateinacht statt des Explorers (nur für Ihren Benutzer, jederzeit rückgängig) |

Deinstallieren über *Einstellungen › Apps* oder das Startmenü. Dabei werden alle Kontextmenü- und Standard-Einträge wieder entfernt.

**Portabel:** `…-windows-x64-portable.zip` entpacken und `dateinacht.exe` starten. Für komplett portablen Betrieb eine Verknüpfung mit `--config-dir .\config` anlegen.

Meldet SmartScreen „Der Computer wurde durch Windows geschützt“, klicken Sie auf *Weitere Informationen › Trotzdem ausführen*.

## Linux

### Der schnelle Weg: Installer

```bash
curl -fsSL https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh | sh
```

Der Installer nimmt automatisch das passende Paket:

* **Debian, Ubuntu, Mint, Pop!_OS:** das `.deb` über `apt` (fragt nach dem `sudo`-Passwort)
* **Fedora, openSUSE, RHEL-Abkömmlinge:** das `.rpm` über `dnf` bzw. `zypper`
* **alle anderen oder ohne `sudo`:** das portable Archiv nach `~/.local/share/dateinacht`, Starter in `~/.local/bin`, Eintrag im Anwendungsmenü, Symbole in allen Größen; die Prüfsumme aus `SHA256SUMS` wird kontrolliert

Optionen (nach `sh -s --` anhängen, z. B. `… | sh -s -- --default`):

| Option | Wirkung |
|---|---|
| `--default` | Dateinacht gleich als Standard-Dateimanager statt GNOME Dateien festlegen |
| `--portable` | kein .deb/.rpm, nur für den eigenen Benutzer, ohne `sudo` |
| `--system` | portables Archiv systemweit nach `/opt/dateinacht` |
| `--version 0.3.0` | bestimmte Version statt der neuesten |
| `--file <Archiv>` | bereits heruntergeladenes `Dateinacht-*-linux-x86_64.tar.gz` verwenden |
| `--uninstall` | Dateinacht entfernen und GNOME Dateien wieder als Standard setzen (Einstellungen bleiben) |

Wer Skripte aus dem Netz nicht direkt ausführen möchte: `install.sh` von der Release-Seite laden, ansehen und mit `sh install.sh` starten.

### Pakete von Hand

| Paket | Installation |
|---|---|
| **Debian, Ubuntu, Mint** | `sudo apt install ./dateinacht_<Version>_amd64.deb` |
| **Fedora** | `sudo dnf install ./dateinacht-<Version>-1.x86_64.rpm` |
| **openSUSE** | `sudo zypper in --allow-unsigned-rpm ./dateinacht-<Version>-1.x86_64.rpm` |
| **Arch, Manjaro, EndeavourOS** | `PKGBUILD` von der Release-Seite in einen leeren Ordner laden, dann `makepkg -si` |
| **AppImage** | `chmod +x Dateinacht-*.AppImage && ./Dateinacht-*.AppImage` |
| **tar.gz** | entpacken und `Dateinacht/dateinacht` starten |

`.deb`, `.rpm` und Arch-Paket installieren nach `/opt/dateinacht`, legen den Befehl `dateinacht` an und tragen Starter, Symbole und AppStream-Daten (für GNOME Software) ein. AppImage und tar.gz tragen sich beim ersten Start selbst ins Anwendungsmenü ein (`~/.local/share/applications`), damit GNOME das richtige Symbol im Dock zeigt.

Benötigt GTK 3 (auf jedem Desktop-Linux vorhanden). Für Netzwerkfreigaben, Wechseldatenträger, Handys, Online-Konten und den Papierkorb nutzt Dateinacht dieselben Dienste wie GNOME Dateien (Nautilus):

| Distribution | Empfohlene Pakete |
|---|---|
| Debian, Ubuntu, Mint | `gvfs-backends gvfs-fuse udisks2 smbclient xdg-utils` (das .deb empfiehlt sie automatisch) |
| Fedora | `gvfs-smb gvfs-fuse gvfs-nfs gvfs-mtp udisks2 samba-client` (das .rpm empfiehlt sie) |
| Arch | `gvfs-smb gvfs-nfs gvfs-mtp gvfs-google udisks2 smbclient` (als optionale Abhängigkeiten im PKGBUILD) |
| openSUSE | `gvfs-backends gvfs-fuse udisks2 samba-client` |

Auf einem normalen GNOME-Desktop ist das meist schon alles installiert.

### GNOME Dateien ersetzen

Beim ersten Start fragt Dateinacht einmal, ob es GNOME Dateien ersetzen soll. Später geht es unter *Einstellungen › System-Integration* oder im Terminal:

```bash
dateinacht --set-default      # Dateinacht öffnet Ordner und „Im Ordner anzeigen“
dateinacht --unset-default    # zurück zu GNOME Dateien
```

Das setzt `xdg-mime` für Ordner und trägt den D-Bus-Dienst `org.freedesktop.FileManager1` unter `~/.local/share/dbus-1/services/` ein. GNOME Dateien bleibt installiert. Details mit Bildern: [Handbuch › GNOME Dateien ersetzen](Handbuch.md#gnome-dateien-ersetzen).

## macOS 12 und neuer

`…-macos.dmg` öffnen und *Dateinacht* auf *Programme* ziehen. Die App läuft nativ auf Intel und Apple Silicon. Ist das Release nicht notarisiert, beim ersten Start Rechtsklick › *Öffnen*.

Damit Dateinacht auf alle Ordner zugreifen darf, unter *Systemeinstellungen › Datenschutz & Sicherheit › Festplattenvollzugriff* Dateinacht hinzufügen (optional).

## Android 7 und neuer

1. `…-android-universal.apk` auf das Gerät laden (oder die passende Datei für Ihre Architektur, meist `arm64-v8a`).
2. Installation aus unbekannten Quellen für Browser bzw. Dateimanager erlauben.
3. Beim ersten Start *Zugriff auf alle Dateien* erlauben.

## iPhone und iPad (iOS 15 und neuer)

Apple erlaubt die Installation außerhalb des App Store nur mit einer Signatur. Ist das IPA unsigniert, installieren Sie es mit [AltStore](https://altstore.io) oder Sideloadly mit Ihrer eigenen Apple-ID. Wer selbst ein Apple-Developer-Konto hat, hinterlegt die Zertifikate wie in [SIGNIERUNG.md](SIGNIERUNG.md) beschrieben – dann baut der Release-Workflow ein fertig signiertes IPA.

## AmigaOS 3.x (68k)

Voraussetzung: MUI 3.8 oder neuer.

```
lha x Dateinacht-<Version>-AmigaOS-68k.lha RAM:
cd RAM:Dateinacht
Installer Install-Dateinacht
```

`Dateinacht.000` ist für 68000/68010 (A500, A600, A2000), `Dateinacht.68k` für 68020 und höher.

## AROS x86_64

```
lha x Dateinacht-<Version>-AROS-x86_64.lha RAM:
cd RAM:Dateinacht
Installer Install-Dateinacht
```

Zune (MUI-kompatibel) ist in AROS enthalten. Auf AROS 68k (z. B. ApolloOS) verwenden Sie das AmigaOS-68k-Archiv.
