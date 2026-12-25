# Logo und Branding

![Banner](out/banner.png)

<p align="center"><img src="out/logo-256.png" width="128" alt="Logo"> <img src="out/logo-macos-1024.png" width="128" alt="macOS-Icon"> <img src="out/dateinacht-symbolic.svg" width="64" alt="Symbolisches Icon"></p>

Dateinacht gehört zur Marke **Tafkardarso**. Achteck mit Neonkante, dunkler Grund, zweifarbiger Schriftzug und Porträt folgen denselben Regeln wie bei Farbnacht und DesktopManager.

| Element | Wert |
|---|---|
| Grund | `#04051A` |
| Cyan / Blau | `#38C6FF` / `#1E6BFF` |
| Violett hell / kräftig | `#C77DFF` / `#B02BFF` |
| Schriftzug und Überschriften | Exo 2, fett kursiv |
| Fließtext | IBM Plex Sans |
| Form | abgeschrägte Ecken statt Rundungen |

## Dateien

| Datei | Zweck |
|---|---|
| `logo.svg` | Master-Logo |
| `logo-klein.svg` | Vereinfachte Fassung für kleine Größen |
| `logo-symbolic.svg` | Einfarbiges Symbol für GNOME-Panels und Menüs |
| `tafkardarso.webp` | Porträt für Banner und Vorschaubild |
| `iconset/*.svg`, `iconset/iconset.png` | 85 Symbole der App und Übersicht |
| `out/logo-*.png` | Logo in 64–1024 px |
| `out/logo-full*` | Randlos (für Android-Adaptive-Icons und Kacheln) |
| `out/logo-macos*` | macOS-Form mit Rand und Schatten |
| `out/dateinacht.ico`, `out/dateinacht.icns` | Windows- und macOS-Icon |
| `out/dateinacht.svg`, `out/dateinacht-klein.svg`, `out/dateinacht-symbolic.svg` | hicolor-Icons für Linux |
| `out/android-*` | Android Adaptive Icon, auch einfarbig |
| `out/banner.png` | Banner für README und Website (1600 × 500) |
| `out/social-preview-1280x640.png` | GitHub *Social preview* (Einstellungen › Allgemein) |
| `out/favicon-*` | Favicons |

![Symbolsatz](iconset/iconset.png)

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
python3 branding/build.py    # Logo, Banner, App-Icons (braucht Chromium/Chrome headless und Pillow)
python3 tools/iconset.py     # Symbolsatz als SVG und Übersicht aus app/lib/ui/icon_set.dart
```
