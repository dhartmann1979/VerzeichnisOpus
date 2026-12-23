---
title: Start
hide:
  - navigation
  - toc
---

<h1 class="vo-sr">VerzeichnisOpus</h1>

<div class="vo-hero" markdown>
![VerzeichnisOpus](assets/banner-1280x640.png)
</div>

<div class="vo-buttons" markdown>
[:material-download: Download](https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest){ .md-button .md-button--primary }
[:material-book-open-variant: Handbuch](Handbuch.md){ .md-button }
[:material-file-pdf-box: Handbuch als PDF](Handbuch.pdf){ .md-button }
[:fontawesome-brands-github: Quelltext](https://github.com/dhartmann1979/VerzeichnisOpus){ .md-button }
</div>

**VerzeichnisOpus** ist der moderne Datei-Explorer mit der Seele des Amiga-Klassikers Directory Opus. Er ersetzt Nautilus, den Windows-Explorer oder den Finder im Alltag und fügt sich unter GNOME nahtlos ein. Er läuft auf Windows, Linux, macOS, Android, iOS sowie nativ auf AmigaOS 68k und AROS.

![VerzeichnisOpus unter GNOME](images/01-explorer-hell.png)

<div class="vo-grid" markdown>
<div markdown>**:material-tab: Tabs und geteilte Ansicht**
Beliebig viele Tabs, zwei Bereiche nebeneinander, Ziehen und Ablegen überall.</div>
<div markdown>**:material-lan: Netzwerk-Scanner**
Findet NAS, Windows-Arbeitsgruppen, Domänen samt Domänencontrollern, Server und Drucker.</div>
<div markdown>**:material-microsoft-onedrive: OneDrive und :material-google-drive: Google Drive**
Direkt angebunden, ohne Sync-Client.</div>
<div markdown>**:material-usb-flash-drive: Laufwerke**
USB-Sticks, Platten und SD-Karten mit Füllstand und sicherem Auswerfen.</div>
<div markdown>**:material-server-network: Alle Protokolle**
SMB, SFTP, FTP, WebDAV und NFS mit Anmeldung inklusive Domäne.</div>
<div markdown>**:material-gesture-tap-button: QuickButtons**
Die frei belegbare Buttonbank von Directory Opus, mit Vorlagen und eigenen Befehlen.</div>
<div markdown>**:material-palette: Ihr Look**
libadwaita-Design, Systemakzent, Hell und Dunkel – oder sieben Retro-Themes.</div>
<div markdown>**:material-cellphone: Mobil**
Eigenes Touch-Layout für Handy und Tablet.</div>
<div markdown>**:material-swap-horizontal: GNOME Dateien ersetzen**
Standard für Ordner und „Im Ordner anzeigen“, Zuletzt verwendet, Vorlagen und PDF-Vorschauen.</div>
<div markdown>**:material-download: In einer Zeile installiert**
Installer für jedes Linux, dazu .deb, .rpm und PKGBUILD.</div>
</div>

## Eindrücke

| | |
|---|---|
| ![Dunkel](images/02-explorer-dunkel.png) | ![Geteilte Ansicht](images/03-geteilt.png) |
| Dunkles Erscheinungsbild | Geteilte Ansicht mit Tabs |
| ![Netzwerk](images/04-netzwerk.png) | ![NAS](images/06-freigabe-fotos.png) |
| Netzwerk-Scanner mit erkannter Domäne | Fotos direkt vom NAS |
| ![Cloud](images/09-cloud.png) | ![Klassisch](images/16-klassisch.png) |
| OneDrive und Google Drive | Das klassische Opus-Layout |
| ![Vorschaubilder](images/23-vorschaubilder.png) | ![GNOME Dateien ersetzen](images/25-standard-frage.png) |
| PDF-Vorschauen wie in GNOME Dateien | GNOME Dateien ersetzen |

![Akzentfarben](images/akzentfarben.png)

## Downloads

Linux in einer Zeile:

```bash
curl -fsSL https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh | sh -s -- --default
```

| System | Paket |
|---|---|
| :fontawesome-brands-windows: Windows 10/11 | Setup.exe (mit Explorer-Kontextmenü) oder portables ZIP |
| :fontawesome-brands-linux: Linux | Installer-Skript, .deb, .rpm, PKGBUILD (Arch), AppImage, tar.gz |
| :fontawesome-brands-apple: macOS 12+ | DMG |
| :fontawesome-brands-android: Android 7+ | APK, AAB |
| :fontawesome-brands-app-store-ios: iOS 15+ | IPA (Sideloading) |
| :material-alpha-a-box: AmigaOS 3.x / AROS | LhA |

Alle Pakete bringen ihre Laufzeitumgebungen mit und werden unter Linux signiert. Details: [Installation](INSTALLATION.md) · [Signierung](SIGNIERUNG.md).
