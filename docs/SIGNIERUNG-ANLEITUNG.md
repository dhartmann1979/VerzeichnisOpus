# Signierung einrichten – Schritt für Schritt

Diese Anleitung führt Sie einmal komplett durch die Einrichtung. Fast alles erledigen die Skripte in
[`tools/signierung/`](https://github.com/dhartmann1979/VerzeichnisOpus/tree/main/tools/signierung): Sie erzeugen Schlüssel,
setzen sichere Passwörter, bauen Zertifikatsanfragen, prüfen alles, sichern es verschlüsselt (auch nach Google Drive oder
OneDrive) und laden es als GitHub-Secrets hoch. Von Hand bleiben nur die Schritte, bei denen ein Anbieter (Apple, eine
Zertifizierungsstelle) Sie im Browser sehen will.

Die technischen Hintergründe stehen in [Signierung](SIGNIERUNG.md).

## Überblick

| Plattform | Kosten | Dauer | Was Sie selbst tun |
|---|---|---|---|
| GPG (Prüfsummen, Linux, Amiga) | kostenlos | 2 Min. | nichts außer Name und E-Mail angeben |
| Android | kostenlos | 1 Min. | nichts |
| Windows | Zertifikat kostenpflichtig (Test kostenlos) | 10 Min. bis einige Tage (Identitätsprüfung) | Zertifikat beim Anbieter bestellen, Zugangsdaten eintippen |
| macOS | Apple Developer Program (99 € pro Jahr) | 20 Min. | Zertifikat im Apple-Portal anlegen, API-Schlüssel anlegen |
| iOS | im Apple Developer Program enthalten | 15 Min. | App-ID, Zertifikat und Provisioning-Profil im Apple-Portal anlegen |

Sie können jede Plattform einzeln und in beliebiger Reihenfolge einrichten. Fehlt ein Secret, baut die Release-Pipeline
das Paket trotzdem, nur eben unsigniert.

!!! warning "Wo die Schlüssel liegen"
    Alles landet in **`~/VerzeichnisOpus-Signierung/`** (nur für Sie lesbar), niemals im Git-Repository.
    `secrets/` enthält je GitHub-Secret eine Datei, `quellen/` die Originaldateien.
    Ein anderer Ort lässt sich mit `export VO_SIGN_DIR=/pfad` wählen.

---

## Schritt 1 – Vorbereitung (einmalig, 5 Min.)

```bash
cd ~/Projekte            # oder wo Sie Ihre Repos haben
git clone https://github.com/dhartmann1979/VerzeichnisOpus.git
cd VerzeichnisOpus
tools/signierung/werkzeuge.sh
```

Das Skript prüft alle Werkzeuge und bietet an, Fehlendes zu installieren (apt, dnf, pacman oder zypper; dafür fragt `sudo`
nach Ihrem Passwort). `rcodesign` für Apple und optional `jsign` für Windows-Cloud-Signierung landen in `~/.local/bin`.

Danach bei GitHub anmelden (öffnet den Browser):

```bash
gh auth login        # GitHub.com → HTTPS → Login with a web browser
```

## Schritt 2 – Assistent starten

```bash
tools/signierung/einrichten.sh
```

Es erscheint ein Menü. Die folgenden Schritte entsprechen den Menüpunkten. Jeder Punkt lässt sich gefahrlos wiederholen;
überschriebene Werte werden als `*.alt-DATUM` aufgehoben.

## Schritt 3 – GPG-Schlüssel (Menü 2)

1. Menüpunkt **2** wählen.
2. Name bestätigen (Vorgabe „VerzeichnisOpus Release“) und eine E-Mail-Adresse eingeben. Sie steht später öffentlich im
   Schlüssel; eine GitHub-noreply-Adresse ist in Ordnung.
3. Gültigkeit bestätigen (3 Jahre).

Fertig. Die Passphrase wird zufällig erzeugt. Zusätzlich entstehen in `quellen/`:

- `VerzeichnisOpus-signing-key.asc` – der öffentliche Schlüssel (darf jeder haben),
- `gpg-widerruf.rev` – Widerrufszertifikat, falls der Schlüssel einmal verloren geht.

## Schritt 4 – Android-Keystore (Menü 3)

1. Menüpunkt **3** wählen, Name und Ländercode bestätigen.

Fertig. Erzeugt wird ein RSA-4096-Schlüssel, gültig bis 2054.

!!! danger "Diesen Keystore nie verlieren"
    Mit einem anderen Schlüssel signierte Versionen lassen sich nicht über eine bereits installierte App installieren.
    Darum gleich danach Schritt 8 (Sicherung) ausführen.

Haben Sie schon einen Keystore? Dann stattdessen: `tools/signierung/android.sh import ~/pfad/zum/keystore.jks`.
Für Google Play verwenden Sie diesen Schlüssel als **Upload-Schlüssel** (Play App Signing).

## Schritt 5 – Windows (Menü 4)

Seit Juni 2023 stellen Zertifizierungsstellen Code-Signing-Zertifikate nur noch auf Hardware-Token oder in Cloud-HSMs
aus. Eine `.pfx`-Datei für GitHub gibt es deshalb nur noch in Sonderfällen. Wählen Sie einen Weg:

| Weg | Für wen | Menü 4 → |
|---|---|---|
| **A – Testzertifikat** | sofort, kostenlos, zum Ausprobieren der Pipeline. Windows zeigt weiter „Unbekannter Herausgeber“. | `a` |
| **B – SSL.com eSigner** (empfohlen für Einzelpersonen in Deutschland) | Cloud-Signierung, funktioniert unter Linux mit jsign | `d` |
| **C – Azure Artifact Signing** | nur Firmen (EU); Einzelpersonen derzeit nur aus USA/Kanada | `e` |
| **D – vorhandene .pfx** oder `.crt` + `.key` | falls Sie ein exportierbares Zertifikat haben | `b` / `c` |

### Weg A – Testzertifikat

Menü **4** → **a**. Fertig. Gut, um den kompletten Ablauf einmal durchzuspielen. Für echte Releases später durch Weg B
oder C ersetzen und die Secrets `WINDOWS_PFX_BASE64`/`WINDOWS_PFX_PASSWORD` auf GitHub löschen.

### Weg B – SSL.com eSigner

1. Auf ssl.com ein **Code Signing Certificate** (OV oder EV) bestellen und die Identitätsprüfung abschließen.
2. Im SSL.com-Konto die Bestellung öffnen, **eSigner** aktivieren und beim Einrichten der Zwei-Faktor-Anmeldung das
   **TOTP-Geheimnis** (die Zeichenkette unter dem QR-Code) notieren.
3. Die **Credential-ID** der Bestellung kopieren (Feld „eSigner credential ID“).
4. Menü **4** → **d**: Benutzername, Passwort, Credential-ID und TOTP-Geheimnis eingeben.

### Weg C – Azure Artifact Signing

1. Im Azure-Portal ein **Artifact Signing Account** anlegen, Identitätsprüfung abschließen, ein **Certificate Profile**
   („Public Trust“) anlegen.
2. Unter *Microsoft Entra ID › App-Registrierungen* eine App anlegen, ein **Client-Secret** erzeugen.
3. Dieser App im Signing-Account die Rolle **„Artifact Signing Certificate Profile Signer“** geben.
4. Menü **4** → **e**: Tenant-ID, Client-ID, Client-Secret, Endpunkt (z. B. `weu.codesigning.azure.net` für Westeuropa),
   Konto- und Profilnamen eingeben. `pruefen.sh` testet die Anmeldung gleich mit.

## Schritt 6 – macOS (Menü 5)

Voraussetzung: Mitgliedschaft im [Apple Developer Program](https://developer.apple.com/programs/) als **Account Holder**
(nur der darf Developer-ID-Zertifikate erstellen).

**6a – Zertifikat**

1. Menü **5** → **a**: E-Mail und Name Ihres Apple-Kontos eingeben. Es entsteht `quellen/apple-macos.csr`.
2. Im Browser [Certificates › +](https://developer.apple.com/account/resources/certificates/add) öffnen,
   **Developer ID Application** wählen (Profiltyp **G2 Sub-CA**), weiter.
3. Die Datei `~/VerzeichnisOpus-Signierung/quellen/apple-macos.csr` hochladen, **Download** klicken.
4. Menü **5** → **b**, Pfad zur heruntergeladenen `.cer` angeben (z. B. `~/Downloads/developerID_application.cer`).

**6b – API-Schlüssel für die Notarisierung**

1. [App Store Connect › Benutzer und Zugriff › Integrationen › App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)
   öffnen, Reiter **Team-Schlüssel**, **+**.
2. Name „VerzeichnisOpus Notarisierung“, Zugriff **Developer**, **Erstellen**.
3. **API-Schlüssel laden** – die Datei `AuthKey_XXXXXXXXXX.p8` gibt es nur **ein einziges Mal**.
4. Oben auf der Seite die **Issuer-ID** kopieren.
5. Menü **5** → **c**: Pfad zur `.p8` angeben, Key-ID bestätigen (wird aus dem Dateinamen gelesen), Issuer-ID einfügen.

## Schritt 7 – iOS (Menü 6)

1. **App-ID anlegen:** [Identifiers › +](https://developer.apple.com/account/resources/identifiers/add/bundleId) →
   *App IDs* → *App* → Beschreibung „VerzeichnisOpus“, **Bundle ID (Explicit): `de.verzeichnisopus.verzeichnisOpus`**.
2. Menü **6** → **a**: Schlüssel und CSR erzeugen.
3. [Certificates › +](https://developer.apple.com/account/resources/certificates/add) → **Apple Distribution** →
   `~/VerzeichnisOpus-Signierung/quellen/apple-ios.csr` hochladen → `.cer` laden.
4. Menü **6** → **b**: Pfad zur `.cer` angeben.
5. **Provisioning-Profil:** [Profiles › +](https://developer.apple.com/account/resources/profiles/add) →
   **App Store Connect** (für TestFlight/App Store) oder **Ad Hoc** (für eigene, registrierte Geräte) →
   App-ID von oben → das eben erstellte Distribution-Zertifikat → Name „VerzeichnisOpus“ → herunterladen.
6. Menü **6** → **c**: Pfad zur `.mobileprovision` angeben. Das Skript prüft Bundle-ID, Ablaufdatum und ob Ihr Zertifikat
   im Profil steckt.

## Schritt 8 – Prüfen und sichern (Menü 7 und 10)

**Prüfen:** Menü **7**. Für jede Plattform erscheint „✔ in Ordnung“, „– nicht eingerichtet“ oder ein Fehler mit Grund
(falsches Passwort, falscher Zertifikatstyp, abgelaufen, Profil passt nicht …).

**Sicherung in Google Drive oder OneDrive:**

1. Menü **10** → **b** (Google Drive) oder **c** (OneDrive). Der Browser öffnet sich, Sie melden sich an und erlauben
   den Zugriff. Bei Google Drive bekommt rclone nur Zugriff auf die Dateien, die es selbst anlegt.
2. Menü **10** → **a**: ein **Sicherungs-Passwort** zweimal eingeben (mind. 12 Zeichen).

Das Archiv wird **vor** dem Hochladen mit GPG (AES-256) verschlüsselt und nach dem Erstellen probeweise wieder geöffnet.
Es liegt danach

- lokal in `~/VerzeichnisOpus-Signierung-Sicherungen/` und
- in der Cloud unter `Sicherungen/VerzeichnisOpus-Signierung/`.

!!! danger "Sicherungs-Passwort notieren"
    Ohne dieses Passwort ist die Sicherung wertlos. Es wird nirgends gespeichert – am besten in einen Passwort-Manager.

Wiederherstellen (z. B. auf einem neuen Rechner): Werkzeuge installieren (Schritt 1), dann
`tools/signierung/sicherung.sh cloud-einrichten gdrive` und `tools/signierung/sicherung.sh wiederherstellen`.

Nach jeder Änderung (neues Zertifikat, neues Profil) die Sicherung wiederholen.

## Schritt 9 – Zu GitHub hochladen (Menü 9)

Menü **9**. Das Skript prüft noch einmal alles, zeigt die Liste der Secrets (neu oder überschrieben) und lädt nach Ihrem
„j“ hoch. Nur vorbereitete Secrets werden gesetzt, andere bleiben unberührt.

Kontrolle auf GitHub: *Repository › Settings › Secrets and variables › Actions* bzw. Menü **8** (Status).

## Schritt 10 – Auf GitHub prüfen (Menü 11)

Menü **11** startet den Workflow **„Signierung prüfen“**. Er prüft die Secrets direkt auf dem GitHub-Runner, also genau
so, wie das Release sie sieht. Das Ergebnis steht als Tabelle in der Zusammenfassung des Laufs unter
*Actions › Signierung prüfen*.

## Schritt 11 – Release bauen

*Actions › Release › Run workflow*, Version eintragen (z. B. `0.3.0`). Im Log der Signier-Schritte steht pro Datei
„signiert: …“. Fehlt ein Secret, steht dort eine gelbe Warnung „… unsigniert“.

---

## Ablaufdaten im Blick behalten

| Was | Gültig | Erneuern mit |
|---|---|---|
| GPG-Schlüssel | 3 Jahre | `gpg --edit-key` → `expire` im Ordner `gnupg/` oder neu erzeugen (Menü 2) |
| Android-Keystore | bis 2054 | nie erneuern, nur sichern |
| Windows-Zertifikat | 1–3 Jahre (je nach Bestellung) | beim Anbieter verlängern, Menü 4 erneut |
| Developer ID Application | 5 Jahre | Menü 5 → a/b mit neuer CSR |
| Apple Distribution | 1 Jahr | Menü 6 → a/b, danach Profil neu erzeugen (6 → c) |
| Provisioning-Profil | 1 Jahr | Menü 6 → c |
| App-Store-Connect-API-Schlüssel | unbegrenzt | nur bei Verlust neu anlegen |

`tools/signierung/pruefen.sh` warnt 30 Tage vor jedem Ablauf.

## Wenn etwas nicht klappt

| Meldung | Ursache und Lösung |
|---|---|
| „Zertifikat passt nicht zum Schlüssel“ | Die `.cer` wurde aus einer anderen CSR erzeugt. Zertifikat bei Apple widerrufen, CSR aus `quellen/` erneut hochladen. |
| „Kein ‚Developer ID Application‘-Zertifikat“ | Im Portal versehentlich „Apple Development“ oder „Mac App Distribution“ gewählt. |
| „Ihr iOS-Distribution-Zertifikat ist nicht im Profil“ | Profil wurde vor dem neuen Zertifikat erzeugt: Profil bearbeiten, Zertifikat anhaken, neu laden. |
| „PKCS12-Keystore: ANDROID_KEY_PASSWORD muss gleich …“ | Bei PKCS12 gibt es nur ein Passwort; `ANDROID_KEY_PASSWORD` leer lassen oder gleich setzen. |
| „Azure-Anmeldung fehlgeschlagen“ | Client-Secret abgelaufen oder falscher Tenant; Rolle „Certificate Profile Signer“ fehlt. |
| `gh: … HTTP 403` beim Hochladen | `gh auth login` erneut, dabei Zugriff auf das Repository erlauben. |
| `rclone config create` bricht ab | `rclone config` von Hand ausführen, Name `vo-gdrive` bzw. `vo-onedrive`, danach Menü 10 → b/c erneut. |

## Die Skripte einzeln

| Skript | Zweck |
|---|---|
| `einrichten.sh` | Menü-Assistent für alle Schritte |
| `werkzeuge.sh` | Werkzeuge prüfen und installieren |
| `gpg.sh` | GPG-Release-Schlüssel erzeugen oder importieren |
| `android.sh` | Keystore erzeugen oder importieren |
| `windows.sh test\|pfx\|pem\|esigner\|azure` | Windows-Signierung einrichten |
| `apple.sh csr\|zertifikat\|api\|profil` | macOS/iOS-Zertifikate, Notarisierung, Profile |
| `pruefen.sh` | alles prüfen (lokal oder mit `--umgebung` im Workflow) |
| `status.sh` | lokal vorbereitet / auf GitHub gesetzt |
| `hochladen.sh` | Secrets mit `gh secret set` setzen (`--trocken` zeigt nur an) |
| `sicherung.sh` | verschlüsselte Sicherung, Google Drive/OneDrive, Wiederherstellung |
