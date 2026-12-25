
---

### Welche Datei brauche ich?

| System | Datei |
|---|---|
| Windows 10/11 (64 Bit) | `…-windows-x64-Setup.exe` (Installer) oder `…-windows-x64-portable.zip` |
| Linux (empfohlen) | `curl -fsSL https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh \| sh` – wählt das passende Paket; `\| sh -s -- --default` ersetzt gleich GNOME Dateien |
| Linux (von Hand) | `dateinacht_…_amd64.deb` (Debian/Ubuntu/Mint), `dateinacht-…-1.x86_64.rpm` (Fedora/openSUSE), `PKGBUILD` (Arch: `makepkg -si`), `…-x86_64.AppImage` (überall) oder `…-linux-x86_64.tar.gz` |
| macOS 12+ (Intel und Apple Silicon) | `…-macos.dmg` |
| Android 7+ | `…-android-universal.apk` (oder die passende Architektur, meist `arm64-v8a`) |
| iPhone/iPad | `…-ios.ipa` (unsigniert: mit AltStore oder Sideloadly installieren) |
| AmigaOS 3.x mit MUI | `…-AmigaOS-68k.lha` |
| AROS x86_64 | `…-AROS-x86_64.lha` |

Dateien mit `VerzeichnisOpus` im Namen sind nur für die automatische Aktualisierung von Version 0.4 da. Der Inhalt ist derselbe.

📖 Handbuch: [`docs/Handbuch.md`](https://github.com/dhartmann1979/VerzeichnisOpus/blob/main/docs/Handbuch.md) oder als PDF im Anhang · 🔐 Prüfen der Downloads: [`docs/SIGNIERUNG.md`](https://github.com/dhartmann1979/VerzeichnisOpus/blob/main/docs/SIGNIERUNG.md)
