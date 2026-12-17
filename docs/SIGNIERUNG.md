# Signierung – alles unter Linux

VerzeichnisOpus wird für jede Plattform auf dem jeweils nötigen System **gebaut**, aber **signiert und verpackt wird ausschließlich unter Linux** (GitHub-Runner `ubuntu-24.04`). Zertifikate und Schlüssel liegen dadurch nur an einer Stelle, und Sie können jeden Schritt auch auf Ihrem eigenen Linux-Rechner nachvollziehen.

| Plattform | Gebaut auf | Signiert unter Linux mit | Ergebnis |
|---|---|---|---|
| Windows | `windows-2022` | **osslsigncode** (Authenticode, SHA-256, Zeitstempel) oder **jsign** (Cloud-HSM) | signierte `.exe`/`.dll`, NSIS-Installer (mit **makensis** unter Linux gebaut) und signiert |
| macOS | `macos-15` | **rcodesign** (apple-codesign): Signatur mit Hardened Runtime, Notarisierung, Stapling | `.app` im ZIP und `.dmg` |
| iOS | `macos-15` | **rcodesign** mit Provisioning-Profil | `.ipa` |
| Android | Linux | **apksigner** (APK v2/v3) und **jarsigner** (AAB) | `.apk`, `.aab` |
| Linux | Linux | **GPG** (abgetrennte `.asc`-Signaturen, optional `dpkg-sig`) | `.AppImage`, `.deb`, `.tar.gz` |
| Amiga/AROS | Linux (Docker) | **GPG** auf die `.lha`-Archive | `.lha` |
| alle | – | **GPG** auf `SHA256SUMS` | Prüfsummen |

!!! tip "Einrichtung per Skript"
    Schlüssel, Zertifikatsanfragen, Prüfung, Sicherung und das Hochladen der Secrets erledigen die Skripte in
    `tools/signierung/`. Die Schritt-für-Schritt-Anleitung dazu: [Signierung einrichten](SIGNIERUNG-ANLEITUNG.md).

Die Skripte liegen in [`packaging/sign/`](https://github.com/dhartmann1979/VerzeichnisOpus/tree/main/packaging/sign). Fehlt ein Geheimnis, läuft der Build trotzdem durch und markiert das Paket im Log als unsigniert.

## GitHub-Secrets

Unter *Repository › Settings › Secrets and variables › Actions* anlegen. Alle Werte, die als „Base64“ markiert sind, erzeugen Sie mit `base64 -w0 datei`.

| Secret | Inhalt |
|---|---|
| `WINDOWS_PFX_BASE64` | Code-Signing-Zertifikat als PKCS#12 (`.pfx`), Base64 |
| `WINDOWS_PFX_PASSWORD` | Passwort der `.pfx` |
| `ESIGNER_USERNAME`, `ESIGNER_PASSWORD`, `ESIGNER_CREDENTIAL_ID`, `ESIGNER_TOTP_SECRET` | statt `.pfx`: SSL.com eSigner (Cloud-HSM, signiert mit jsign) |
| `AZURE_TENANT_ID`, `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET`, `AZURE_SIGNING_ENDPOINT`, `AZURE_SIGNING_ACCOUNT`, `AZURE_SIGNING_PROFILE` | statt `.pfx`: Azure Artifact Signing (signiert mit jsign) |
| `APPLE_CERT_P12_BASE64` | „Developer ID Application“-Zertifikat samt Schlüssel als `.p12`, Base64 |
| `APPLE_CERT_PASSWORD` | Passwort der `.p12` |
| `APPLE_API_ISSUER` | App-Store-Connect-API: Issuer-ID |
| `APPLE_API_KEY_ID` | App-Store-Connect-API: Key-ID |
| `APPLE_API_PRIVATE_KEY` | Inhalt der `AuthKey_XXXX.p8` |
| `IOS_CERT_P12_BASE64` | „Apple Distribution“-Zertifikat als `.p12`, Base64 |
| `IOS_CERT_PASSWORD` | Passwort dazu |
| `IOS_PROVISION_PROFILE_BASE64` | Provisioning-Profil (`.mobileprovision`), Base64 |
| `ANDROID_KEYSTORE_BASE64` | Upload-/Release-Keystore (`.jks`), Base64 |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore-Passwort |
| `ANDROID_KEY_ALIAS` | Alias des Schlüssels |
| `ANDROID_KEY_PASSWORD` | Schlüssel-Passwort (falls abweichend) |
| `GPG_PRIVATE_KEY` | privater GPG-Schlüssel, ASCII-armored |
| `GPG_PASSPHRASE` | Passphrase dazu |

**Base64 richtig erzeugen:** unter Linux/macOS `base64 -w0 zertifikat.pfx` (macOS: `base64 -i zertifikat.pfx`), unter Windows `[Convert]::ToBase64String([IO.File]::ReadAllBytes("zertifikat.pfx"))` in PowerShell. Auch die Ausgabe von `certutil -encode` mit den `-----BEGIN…`-Zeilen wird akzeptiert. Alte PFX-Dateien (RC2/3DES) werden automatisch umgewandelt. Ist das Zertifikat nicht lesbar oder das Passwort falsch, baut der Release-Workflow trotzdem und markiert die Windows-Dateien im Log als unsigniert.

## Schlüssel unter Linux erzeugen

### Android-Keystore

```bash
keytool -genkeypair -v -keystore verzeichnisopus.jks -alias verzeichnisopus \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=VerzeichnisOpus, O=VerzeichnisOpus-Projekt, C=DE"
base64 -w0 verzeichnisopus.jks   # -> ANDROID_KEYSTORE_BASE64
```

Den Keystore gut sichern: Ohne ihn lassen sich Updates nicht mehr über die alte Version installieren.

### GPG-Schlüssel

```bash
gpg --quick-generate-key "VerzeichnisOpus Release <releases@example.org>" ed25519 sign 3y
gpg --armor --export-secret-keys "VerzeichnisOpus Release"   # -> GPG_PRIVATE_KEY
```

Der öffentliche Schlüssel wird jedem Release als `VerzeichnisOpus-signing-key.asc` beigelegt.

### Windows

Ein vertrauenswürdiges Authenticode-Zertifikat stellt eine Zertifizierungsstelle aus (z. B. Certum Open Source Code Signing, SSL.com, Sectigo). Seit 2023 liegen neue Zertifikate meist auf einem Hardware-Token oder in einem Cloud-HSM; osslsigncode unterstützt dafür PKCS#11 (`-pkcs11module … -key …`). Für Tests genügt ein selbstsigniertes Zertifikat:

```bash
openssl req -x509 -newkey rsa:3072 -nodes -keyout test.key -out test.crt -days 365 -subj "/CN=VerzeichnisOpus Test"
openssl pkcs12 -export -inkey test.key -in test.crt -out test.pfx
WINDOWS_PFX_FILE=test.pfx WINDOWS_PFX_PASSWORD=… packaging/sign/sign-windows.sh Setup.exe
```

### Apple (macOS und iOS)

Zertifikate gibt es nur mit einer Mitgliedschaft im Apple Developer Program. rcodesign kann Schlüssel und Zertifikatsanfrage komplett unter Linux erzeugen:

```bash
rcodesign generate-certificate-signing-request --csr-pem-path csr.pem --pem-source key.pem
# csr.pem im Apple-Developer-Portal hochladen, Zertifikat (.cer) herunterladen, dann:
openssl x509 -inform der -in developerID_application.cer -out cert.pem
openssl pkcs12 -export -inkey key.pem -in cert.pem -out apple.p12
```

Für die Notarisierung legen Sie in App Store Connect unter *Benutzer und Zugriff › Integrationen* einen API-Schlüssel an.

## Downloads prüfen

```bash
gpg --import VerzeichnisOpus-signing-key.asc
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS --ignore-missing
```

Windows: Rechtsklick auf die `.exe` › *Eigenschaften › Digitale Signaturen*.
macOS: `spctl -a -vv /Applications/VerzeichnisOpus.app`.
Android: `apksigner verify --print-certs VerzeichnisOpus-…apk`.
