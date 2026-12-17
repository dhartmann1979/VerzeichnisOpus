<p align="center"><img src="docs/images/icon.png" width="128" alt="VerzeichnisOpus"></p>

<h1 align="center">VerzeichnisOpus</h1>

<p align="center"><b>Der Zwei-Listen-Dateimanager aus Amiga-Tagen – neu gebaut für heute.</b><br>
Windows · Linux · macOS · Android · iOS · AmigaOS 68k · AROS</p>

<p align="center">
<a href="https://github.com/dhartmann1979/VerzeichnisOpus/releases"><b>⬇ Download</b></a> ·
<a href="docs/Handbuch.md"><b>📖 Handbuch</b></a> ·
<a href="docs/INSTALLATION.md">Installation</a> ·
<a href="docs/SIGNIERUNG.md">Signierung</a> ·
<a href="docs/ENTWICKLUNG.md">Entwicklung</a>
</p>

![VerzeichnisOpus im Theme „Opus 4 Klassik“](docs/images/01-hauptfenster.png)

Wer in den 90ern einen Amiga hatte, kennt es: links die **Quelle**, rechts das **Ziel**, unten eine bunte Bank aus Knöpfen, die alles erledigen. VerzeichnisOpus bringt genau dieses Gefühl auf jeden Rechner und jedes Handy – mit moderner Technik, Themes von Workbench 1.3 bis Neon Synthwave und Knöpfen, die Sie komplett selbst belegen.

## Was es kann

* **Zwei Listen, ein Prinzip:** Klick macht eine Liste zur Quelle, Befehle wirken von der Quelle ins Ziel. Ziehen und Ablegen inklusive.
* **QuickButtons nach Wunsch:** beliebig viele Bänke, jeder Knopf mit Links- *und* Rechtsklick-Funktion, eigenen Farben und Tooltip.
* **Vorlagen:** Klassisch (Opus 4), Modern minimal, Power-User mit Shell-Befehlen, Mobil kompakt.
* **Eigene Befehle:** beliebige Shell-Kommandos mit Platzhaltern für Auswahl, Quelle und Ziel.
* **Alles Wichtige eingebaut:** Kopieren, Verschieben, Löschen, Umbenennen, Duplizieren, Vergleichen, Verzeichnisgrößen, Text-, Hex- und Bildbetrachter, Laufwerke und Lesezeichen.
* **Sieben Themes** plus Röhrenmonitor-Effekt, Skalierung, Deutsch und Englisch.
* **Handy-tauglich:** eigenes Touch-Layout mit A/B-Umschaltung.
* **Echter Amiga-Port** in C mit MUI für AmigaOS 3.x (68000/68020+) und AROS.
* **Saubere Pakete:** signierbarer Windows-Installer, AppImage, .deb, DMG, APK/AAB, IPA, LhA – alles mit eingebauten Laufzeitumgebungen, signiert unter Linux.

| | |
|---|---|
| ![Themes](docs/images/themes-galerie.png) | ![Button-Editor](docs/images/03-editor-markiert.png) ![Handy](docs/images/06-mobil.png) |

## Downloads

Die fertigen Pakete stehen unter [Releases](https://github.com/dhartmann1979/VerzeichnisOpus/releases):

| System | Paket |
|---|---|
| Windows 10/11 | Setup.exe oder portables ZIP |
| Linux | AppImage, .deb, tar.gz |
| macOS 12+ | DMG |
| Android 7+ | APK (oder AAB) |
| iOS 15+ | IPA (Sideloading) |
| AmigaOS 3.x mit MUI | LhA (68000 und 68020+) |
| AROS x86_64 | LhA |

Die Installation für jedes System beschreibt [docs/INSTALLATION.md](docs/INSTALLATION.md).

## Selbst bauen

```bash
cd app && flutter pub get && flutter run      # Flutter 3.50
amiga/build.sh                                # Amiga/AROS (Docker)
```

Mehr dazu in [docs/ENTWICKLUNG.md](docs/ENTWICKLUNG.md). Ein Release entsteht mit einem Tag `vX.Y.Z` vollautomatisch über GitHub Actions.

## Rechtliches

VerzeichnisOpus ist freie Software unter der [MIT-Lizenz](LICENSE). Es ist ein unabhängiges Projekt, inspiriert vom Bedienkonzept des klassischen Directory Opus, und steht in keiner Verbindung zu GPSoftware. Es enthält keinen Code, keine Grafiken und keine Texte des Originals. Die Schriften VT323 und JetBrains Mono stehen unter der SIL Open Font License.
