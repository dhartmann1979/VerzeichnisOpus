# OneDrive und Google Drive einrichten

VerzeichnisOpus spricht direkt mit der **Microsoft-Graph-API** (OneDrive) und der **Google-Drive-API**. Es braucht keinen Sync-Client. Beide Anbieter verlangen aber, dass jede App, die auf Dateien zugreift, bei ihnen **registriert** ist. Die Registrierung ist kostenlos und dauert etwa fünf Minuten. Sie liefert eine **Client-ID**, die Sie einmal in VerzeichnisOpus eintragen.

> Wer VerzeichnisOpus selbst baut oder verteilt, kann die IDs auch fest einbauen, siehe [unten](#client-ids-fest-einbauen). Dann entfällt der Schritt für alle Benutzer.

![Cloud-Konto hinzufügen](images/21-cloud-dialog.png)

> **Unter GNOME geht es ohne Registrierung:** Melden Sie Google, Microsoft 365, Nextcloud oder WebDAV in *Einstellungen › Online-Konten* an (Schalter *Dateien* an). VerzeichnisOpus zeigt diese Konten automatisch unter *Cloud* und greift über GVfs darauf zu – keine Client-ID, kein Passwort in VerzeichnisOpus. Siehe [Handbuch](Handbuch.md#gnome-online-konten-handys-und-kameras). Die folgende Einrichtung brauchen Sie nur für Windows, macOS, Android, iOS und Linux ohne GNOME.

## Microsoft OneDrive

Gilt für private Microsoft-Konten (outlook.com, hotmail, live) und für OneDrive for Business (Microsoft 365).

1. Öffnen Sie <https://entra.microsoft.com> › **Identität › Anwendungen › App-Registrierungen › Neue Registrierung**. Ein privates Microsoft-Konto genügt.
2. **Name:** `VerzeichnisOpus`.
3. **Unterstützte Kontotypen:** *Konten in einem beliebigen Organisationsverzeichnis und persönliche Microsoft-Konten*.
4. **Umleitungs-URI:** leer lassen. Auf **Registrieren** klicken.
5. Kopieren Sie auf der Übersichtsseite die **Anwendungs-ID (Client-ID)**.
6. Unter **Authentifizierung** ganz unten **Öffentliche Clientflows zulassen** auf **Ja** stellen und speichern. Das ist nötig für die Anmeldung per Gerätecode.
7. Unter **API-Berechtigungen** sind `User.Read` bereits vorhanden. Fügen Sie *Microsoft Graph › Delegierte Berechtigungen* `Files.ReadWrite.All` und `offline_access` hinzu. Eine Administratorzustimmung ist für persönliche Konten nicht nötig.

In VerzeichnisOpus: *Cloud-Konto hinzufügen › Microsoft OneDrive*, Client-ID einfügen, **Weiter**. Es erscheint ein Code. Öffnen Sie <https://microsoft.com/devicelogin> (der Browser öffnet sich automatisch), geben Sie den Code ein und melden Sie sich an. VerzeichnisOpus merkt das sofort und zeigt das Konto in der Seitenleiste.

**Firmenkonten:** Erlaubt Ihr Unternehmen keine Benutzerzustimmung, muss ein Administrator der App einmal zustimmen (*Unternehmensanwendungen › VerzeichnisOpus › Berechtigungen › Administratorzustimmung erteilen*).

## Google Drive

1. Öffnen Sie <https://console.cloud.google.com> und legen Sie ein Projekt an, z. B. `VerzeichnisOpus`.
2. **APIs & Dienste › Bibliothek** › *Google Drive API* › **Aktivieren**.
3. **APIs & Dienste › OAuth-Zustimmungsbildschirm** (bzw. *Google Auth Platform*): Typ **Extern**, App-Name `VerzeichnisOpus`, Ihre E-Mail als Support- und Entwickleradresse. Unter **Zielgruppe › Testnutzer** tragen Sie Ihr Google-Konto ein (solange die App im Testmodus ist, dürfen sich nur Testnutzer anmelden).
4. **Datenzugriff** bzw. *Bereiche*: `https://www.googleapis.com/auth/drive` hinzufügen.
5. **Clients › Client erstellen**, Anwendungstyp **Desktop-App**, Name `VerzeichnisOpus`.
6. Kopieren Sie **Client-ID** und **Clientschlüssel**. Bei Desktop-Apps gilt der Schlüssel laut Google nicht als geheim.

In VerzeichnisOpus: *Cloud-Konto hinzufügen › Google Drive*, Client-ID und Schlüssel einfügen, **Weiter**. Ihr Browser öffnet die Google-Anmeldung. Nach der Freigabe leitet Google an VerzeichnisOpus zurück (`http://127.0.0.1:<Port>`, mit PKCE gesichert), das Konto erscheint in der Seitenleiste.

Solange die App im Testmodus ist, läuft die Anmeldung nach 7 Tagen ab, dann melden Sie sich einfach neu an. Wer das nicht möchte, setzt den Veröffentlichungsstatus auf *In Produktion*. Bei nur wenigen Nutzern ist dafür keine Google-Prüfung nötig, Google zeigt dann aber einen Hinweis „nicht verifiziert“.

## Was funktioniert

| Funktion | OneDrive | Google Drive |
|---|---|---|
| Ordner durchsuchen, sortieren, suchen im Ordner | ✓ | ✓ |
| Datei öffnen (lädt in einen temporären Ordner) | ✓ | ✓ (Docs/Tabellen/Präsentationen als .docx/.xlsx/.pptx) |
| Herunterladen (Kopieren in einen lokalen Ordner, Ziehen und Ablegen) | ✓ | ✓ |
| Hochladen, auch große Dateien (in Blöcken, fortsetzbar) | ✓ | ✓ |
| Ordner anlegen, umbenennen | ✓ | ✓ |
| Löschen | in den OneDrive-Papierkorb | in den Drive-Papierkorb |
| Speicherbelegung in der Seitenleiste | ✓ | ✓ |
| Mit mir geteilt / Freigegebene Ablagen | – | – |

**Lokale Sync-Ordner** werden zusätzlich erkannt und unter *Cloud* angezeigt: der OneDrive-Ordner unter Windows (Umgebungsvariablen `OneDrive*`) und `~/OneDrive*`, Google Drive für Desktop (`~/Google Drive`, macOS `~/Library/CloudStorage`), unter Linux zusätzlich alle GNOME-Online-Konten (siehe oben).

## Datenschutz

* Die Anmeldung läuft vollständig bei Microsoft bzw. Google. VerzeichnisOpus sieht Ihr Passwort nie.
* Gespeichert werden nur die Zugriffstokens, in `cloud-accounts.json` im Konfigurationsordner, nur für Ihren Benutzer lesbar (Linux/macOS: Rechte 600).
* Konto entfernen: *Einstellungen › Cloud-Konten › Entfernen*. Zusätzlich können Sie den Zugriff bei <https://account.live.com/consent/Manage> bzw. <https://myaccount.google.com/permissions> widerrufen.
* VerzeichnisOpus spricht nur mit `login.microsoftonline.com`, `graph.microsoft.com`, `accounts.google.com`, `oauth2.googleapis.com` und `www.googleapis.com`.

## Client-IDs fest einbauen

Beim Bauen können die IDs per `--dart-define` mitgegeben werden:

```bash
flutter build linux --release \
  --dart-define=VO_MS_CLIENT_ID=<Anwendungs-ID> \
  --dart-define=VO_GOOGLE_CLIENT_ID=<Client-ID> \
  --dart-define=VO_GOOGLE_CLIENT_SECRET=<Clientschlüssel>
```

Der Release-Workflow liest dafür die **Repository-Variablen** (nicht Secrets) `VO_MS_CLIENT_ID`, `VO_GOOGLE_CLIENT_ID` und `VO_GOOGLE_CLIENT_SECRET` (*Settings › Secrets and variables › Actions › Variables*). Sind sie leer, tragen die Benutzer ihre eigenen IDs ein.
