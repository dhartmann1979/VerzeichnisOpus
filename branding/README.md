# Logo und Branding

<p align="center"><img src="out/logo-256.png" width="128" alt="Logo"> <img src="out/logo-macos-1024.png" width="128" alt="macOS-Icon"> <img src="out/verzeichnisopus-symbolic.svg" width="64" alt="Symbolisches Icon"></p>

![Banner](out/banner-1280x640.png)

Das Logo zeigt zwei Ordnerlisten (Quelle und Ziel) über einer Reihe bunter QuickButtons, auf einem Verlauf von Violett zu GNOME-Blau. Die Farben der Knöpfe sind die vier klassischen Opus-Farben.

## Dateien

| Datei | Zweck |
|---|---|
| `logo.svg` | Master-Logo (512 × 512, abgerundetes Quadrat) |
| `logo-symbolic.svg` | Einfarbiges Symbol für GNOME-Panels und Menüs |
| `banner.svg` | Banner mit Logo, Name und Slogan |
| `out/logo-*.png` | Logo in 64–1024 px |
| `out/logo-full.svg`, `out/logo-full-1024.png` | Randlos (für Android-Adaptive-Icons und Kacheln) |
| `out/logo-macos.svg`, `out/logo-macos-1024.png` | macOS-Big-Sur-Form mit Rand und Schatten |
| `out/verzeichnisopus.ico` | Windows-Icon (16–256 px) |
| `out/verzeichnisopus.icns` | macOS-Icon |
| `out/verzeichnisopus.svg`, `out/verzeichnisopus-symbolic.svg` | hicolor-Icons für Linux |
| `out/android-foreground-1024.png`, `out/android-background*.png` | Android Adaptive Icon |
| `out/banner-1280x640.png`, `out/banner-640x320.png` | Banner für README und Website |
| `out/social-preview-1280x640.png` | GitHub *Social preview* (Einstellungen › Allgemein) |
| `out/favicon-*.png`, `out/favicon.ico` | Favicons 16/32/180 (Apple Touch)/192/512 |

## Wo die Icons landen

| System | Ort im Repository |
|---|---|
| Windows | `app/windows/runner/resources/app_icon.ico` (auch für den Installer) |
| macOS | `app/macos/Runner/Assets.xcassets/AppIcon.appiconset/` |
| Linux | `packaging/linux/icons/hicolor/*/apps/` und `app/assets/icon/` (Fenstericon) |
| Android | `app/android/app/src/main/res/mipmap-*` (klassisch und adaptiv) |
| iOS | `app/ios/Runner/Assets.xcassets/AppIcon.appiconset/` |
| Website | `docs/assets/` (Logo, Favicon, Banner) |

## Neu erzeugen

```bash
python3 branding/build.py   # braucht Chromium/Chrome headless und Pillow
```

Das Skript rendert alle Varianten aus den SVG-Vorlagen und verteilt sie in die Plattform-Ordner.
