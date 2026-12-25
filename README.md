<p align="center"><img src="docs/assets/banner.png" alt="Dateinacht – der Dateimanager im Tafkardarso-Design"></p>

<p align="center"><b>Dein Dateimanager für die Nacht.</b><br>
Tabs · geteilte Ansicht · NAS-, Arbeitsgruppen- und Domänen-Scanner · OneDrive · Google Drive · QuickButtons<br>
Windows · Linux (GNOME) · macOS · Android · iOS · AmigaOS 68k · AROS</p>

<p align="center">
<a href="https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest"><img src="https://img.shields.io/github/v/release/dhartmann1979/VerzeichnisOpus?label=Download&color=1E6BFF" alt="Download"></a>
<a href="https://github.com/dhartmann1979/VerzeichnisOpus/actions/workflows/ci.yml"><img src="https://github.com/dhartmann1979/VerzeichnisOpus/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/Lizenz-MIT-B02BFF" alt="MIT"></a>
</p>

<p align="center">
<a href="https://github.com/dhartmann1979/VerzeichnisOpus/releases"><b>⬇ Download</b></a> ·
<a href="https://dhartmann1979.github.io/VerzeichnisOpus/"><b>🌐 Doku-Website</b></a> ·
<a href="docs/Handbuch.md"><b>📖 Handbuch</b></a> (<a href="docs/Handbuch.pdf">PDF</a>) ·
<a href="docs/INSTALLATION.md">Installation</a> ·
<a href="docs/NETZWERK.md">Netzwerk</a> ·
<a href="docs/CLOUD.md">Cloud</a> ·
<a href="docs/ENTWICKLUNG.md">Entwicklung</a>
</p>

![Das Hauptfenster von Dateinacht](docs/images/01-explorer.png)

Dateinacht ersetzt den Datei-Explorer Ihres Systems und bringt sein eigenes Gesicht mit: das kantige, dunkle Tafkardarso-Design mit Neonkanten und 85 eigenen Symbolen. Auf Wunsch folgt es stattdessen Hell, Dunkel und der Akzentfarbe Ihres Systems. Dazu kommt alles, was Nautilus, Explorer und Finder einzeln fehlt. Und wer in den 90ern einen Amiga hatte, schaltet mit einem Klick auf das klassische Zwei-Listen-Layout um.

> **Neuer Name:** Bis Version 0.4 hieß dieses Programm *VerzeichnisOpus*. Einstellungen werden auf Windows, Linux und macOS übernommen, siehe [Umstieg](docs/Handbuch.md#umstieg-von-verzeichnisopus).

## Was es kann

| | |
|---|---|
| 🗂 **Tabs und geteilte Ansicht** | Beliebig viele Tabs pro Bereich, zwei Bereiche nebeneinander, Ziehen und Ablegen zwischen allem. |
| 🧰 **Symbolleiste und Kontextmenüs** | Kopieren, Ausschneiden, Einfügen, Umbenennen (auch mehrere mit Muster), Papierkorb, ZIP packen und entpacken, Eigenschaften, Terminal hier. |
| 🔎 **Rekursive Suche** | Durchsucht Unterordner, zeigt Treffer live mit Fundort. |
| 💾 **Laufwerke und USB** | Erkennt Platten, USB-Sticks und SD-Karten automatisch, mit Füllstand und sicherem Auswerfen. |
| 🌐 **Netzwerk-Scanner** | Findet NAS, Windows-Arbeitsgruppen, Domänen samt Domänencontrollern, Linux-Server und Drucker – per Portscan, NetBIOS, mDNS und DNS-SRV. |
| 🔌 **Alle Protokolle** | SMB/CIFS, SFTP/SSH, FTP, WebDAV (Nextcloud), NFS – mit Anmeldung inklusive Domäne. |
| ☁️ **OneDrive und Google Drive** | Direkt angebunden, ohne Sync-Client: durchsuchen, öffnen, hoch- und herunterladen. Unter GNOME zusätzlich alle **GNOME-Online-Konten** (Google, Microsoft 365, Nextcloud, WebDAV) ohne Einrichtung. |
| 📱 **Handys und Kameras** | Android (MTP), iPhone/iPad (AFC) und Digitalkameras über GVfs – wie in GNOME Files. |
| 🎛 **QuickButtons** | Frei belegbare Buttonbank mit Vorlagen und eigenen Shell-Befehlen. |
| 🎨 **Optik** | Tafkardarso-Design, dazu Hell/Dunkel mit Systemakzent, Liste oder Kacheln mit Vorschaubildern, dazu sieben Retro-Themes im klassischen Layout. |
| 🖥 **GNOME Dateien ersetzen** | Mit einem Klick (oder `dateinacht --set-default`) Standard für Ordner und „Im Ordner anzeigen“, auch wenn es nicht läuft. Zuletzt verwendet, Vorlagen für *Neues Dokument*, PDF- und Video-Vorschauen wie in Nautilus. Explorer-Kontextmenü unter Windows, AppStream für GNOME Software. |
| 🔄 **Automatische Updates** | Prüft beim Start und stündlich die GitHub-Releases, lädt im Hintergrund, prüft die SHA256-Summe und aktualisiert mit einem Klick – auf allen Plattformen. |
| 📱 **Handy und Tablet** | Eigenes Touch-Layout mit Schublade, Tabs und unterer Leiste. |
| 🕹 **Amiga** | Nativer C/MUI-Port für AmigaOS 3.x (68000/68020+) und AROS. |

## Bilder

| | |
|---|---|
| ![Hell](docs/images/02-explorer-hell.png) | ![Geteilte Ansicht](docs/images/03-geteilt.png) |
| Helles Erscheinungsbild | Geteilte Ansicht mit Tabs |
| ![Netzwerk](docs/images/04-netzwerk.png) | ![NAS-Freigabe](docs/images/06-freigabe-fotos.png) |
| Netzwerk-Scanner mit Domäne | Fotos direkt vom NAS |
| ![Cloud](docs/images/09-cloud.png) | ![Klassisch](docs/images/16-klassisch.png) |
| OneDrive und Google Drive | Klassisches Zwei-Listen-Layout mit QuickButtons |
| ![Vorschaubilder](docs/images/23-vorschaubilder.png) | ![GNOME Dateien ersetzen](docs/images/25-standard-frage.png) |
| PDF-Vorschauen wie in GNOME Dateien | GNOME Dateien ersetzen – mit einem Klick |

<p align="center"><img src="docs/images/19-mobil.png" height="420" alt="Handy im Tafkardarso-Design"> <img src="docs/images/19b-mobil-hell.png" height="420" alt="Handy hell"></p>

![Akzentfarben](docs/images/akzentfarben.png)

## Downloads

**Linux in einer Zeile** (wählt .deb, .rpm oder das portable Archiv, `--default` ersetzt gleich GNOME Dateien):

```bash
curl -fsSL https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh | sh -s -- --default
```

Die fertigen Pakete stehen unter [Releases](https://github.com/dhartmann1979/VerzeichnisOpus/releases). Alle Laufzeitumgebungen sind enthalten.

| System | Paket |
|---|---|
| Windows 10/11 | signierbarer Setup.exe (mit Explorer-Kontextmenü) oder portables ZIP |
| Linux | Installer-Skript, .deb, .rpm, Arch-PKGBUILD, AppImage, tar.gz |
| macOS 12+ | DMG |
| Android 7+ | APK (oder AAB) |
| iOS 15+ | IPA (Sideloading) |
| AmigaOS 3.x mit MUI | LhA (68000 und 68020+) |
| AROS x86_64 | LhA |

Die Installation beschreibt [docs/INSTALLATION.md](docs/INSTALLATION.md), die Prüfung der Signaturen [docs/SIGNIERUNG.md](docs/SIGNIERUNG.md).

## Dokumentation

* [Handbuch](docs/Handbuch.md) mit markierten Screenshots, auch als [PDF](docs/Handbuch.pdf) und auf der [Doku-Website](https://dhartmann1979.github.io/VerzeichnisOpus/)
* [Netzwerk, NAS und Domänen](docs/NETZWERK.md)
* [OneDrive und Google Drive einrichten](docs/CLOUD.md)
* [Installation](docs/INSTALLATION.md) · [Signierung](docs/SIGNIERUNG.md) · [Entwicklung](docs/ENTWICKLUNG.md) · [Logo und Branding](branding/README.md) · [Änderungen](CHANGELOG.md)

## Selbst bauen

```bash
cd app && flutter pub get && flutter run      # Flutter 3.50
amiga/build.sh                                # Amiga/AROS (Docker)
```

Mehr dazu in [docs/ENTWICKLUNG.md](docs/ENTWICKLUNG.md).

## Rechtliches

Dateinacht ist freie Software unter der [MIT-Lizenz](LICENSE). Name, Logo, Porträt und Symbolsatz gehören zur Marke Tafkardarso. Microsoft, OneDrive, Google und Google Drive sind Marken ihrer Inhaber. Die Schriften Exo 2, IBM Plex Sans, Inter, VT323 und JetBrains Mono stehen unter der SIL Open Font License.
