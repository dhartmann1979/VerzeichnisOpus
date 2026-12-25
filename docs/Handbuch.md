---
title: "Dateinacht – Handbuch"
subtitle: "Version 0.5.0"
lang: de
---

# Dateinacht – Handbuch

![Dateinacht](images/icon.png){width=96px}

Dateinacht ist ein moderner Dateimanager, der den vollen Ersatz für den Datei-Explorer Ihres Systems übernehmen kann. Er hat **Tabs**, **Symbolleisten**, eine **geteilte Ansicht**, **Netzwerk-Scanner** für NAS, Windows-Arbeitsgruppen und Domänen, **Cloud-Laufwerke** (OneDrive, Google Drive) und **Wechseldatenträger**. Das Aussehen kommt aus der Tafkardarso-Familie: dunkel, kantig, mit Neonkanten und eigenem Symbolsatz. Wer es ruhiger mag, stellt auf Hell, Dunkel oder die Farben des Systems um.

Dazu kommen frei belegbare **QuickButtons** und ein **klassisches Zwei-Listen-Layout** mit Quelle, Ziel, Buttonbank und Retro-Themes, wie man es von Dateimanagern der Amiga-Zeit kennt.

Das Programm läuft auf **Windows, Linux, macOS, Android und iOS**. Ein nativer MUI-Port läuft auf **AmigaOS 3.x (68k)** und **AROS**.

> Dateinacht hieß bis Version 0.4 *VerzeichnisOpus*. Was beim Umstieg passiert, steht unter [Umstieg von VerzeichnisOpus](#umstieg-von-verzeichnisopus).

## Inhalt

**Teil 1 – Der moderne Explorer**

1. [Das Hauptfenster](#das-hauptfenster)
2. [Erscheinungsbild und Akzentfarben](#erscheinungsbild-und-akzentfarben)
3. [Navigieren und Tabs](#navigieren-und-tabs)
4. [Geteilte Ansicht](#geteilte-ansicht)
5. [Dateien auswählen und bearbeiten](#dateien-auswählen-und-bearbeiten)
6. [Suchen](#suchen)
7. [Laufwerke und Wechseldatenträger](#laufwerke-und-wechseldatenträger)
8. [Netzwerk: NAS, Arbeitsgruppen und Domänen](#netzwerk-nas-arbeitsgruppen-und-domänen)
9. [Mit einem Server verbinden](#mit-einem-server-verbinden)
10. [Cloud: OneDrive und Google Drive](#cloud-onedrive-und-google-drive)
    * [GNOME-Online-Konten, Handys und Kameras](#gnome-online-konten-handys-und-kameras)
11. [QuickButtons im modernen Layout](#quickbuttons-im-modernen-layout)
12. [Hauptmenü](#hauptmenü)
13. [Einstellungen](#einstellungen)
14. [GNOME Dateien ersetzen](#gnome-dateien-ersetzen)
    * [Automatische Updates](#automatische-updates)
15. [Handy und Tablet](#handy-und-tablet)
16. [Tastenkürzel](#tastenkürzel)

**Teil 2 – Das klassische Zwei-Listen-Layout**

17. [Klassisches Zwei-Listen-Layout](#klassisches-zwei-listen-layout)

**Teil 3 – Allgemeines**

18. [Umstieg von VerzeichnisOpus](#umstieg-von-verzeichnisopus)
19. [Konfiguration sichern und übertragen](#konfiguration-sichern-und-übertragen)
20. [Die Amiga-Version](#die-amiga-version)
21. [Kommandozeile](#kommandozeile)
22. [Fragen und Probleme](#fragen-und-probleme)

---

## Das Hauptfenster

![Das Hauptfenster mit nummerierten Bereichen](images/01-explorer-markiert.png)

| Nr. | Bereich | Was es tut |
|----:|---------|------------|
| 1 | **Seitenleiste ein/aus und App-Name** | Das linke Symbol blendet die Seitenleiste ein und aus (**F9**). |
| 2 | **Zurück · Vor · Hoch** | Wie im Browser. Auch mit **Alt + ←/→/↑** oder der **Rücktaste**. |
| 3 | **Pfadleiste** | Zeigt den Ort als anklickbare Stationen („Brotkrumen“). Ein Klick auf eine Station springt dorthin. **Strg + L** oder ein Klick in den freien Bereich macht ein Eingabefeld daraus, in das Sie einen Pfad oder eine Adresse wie `smb://nas/fotos` tippen. |
| 4 | **Suche** | Öffnet das Suchfeld (**Strg + F**), siehe [Suchen](#suchen). |
| 5 | **Liste / Kacheln** | Wechselt zwischen Detailliste (**Strg + 1**) und Kachelansicht mit Vorschaubildern (**Strg + 2**). |
| 6 | **Geteilte Ansicht** | Zeigt zwei Bereiche nebeneinander (**F3**). |
| 7 | **Hauptmenü** | Neues Fenster, Server, Cloud, Ansicht, klassisches Layout, Einstellungen, Tastenkürzel, Über. |
| 8 | **Symbolleiste** | Neuer Ordner, Ausschneiden, Kopieren, Einfügen, Umbenennen, Löschen, Komprimieren (ZIP), Eigenschaften. Rechts: Sortieren, versteckte Dateien, Terminal hier öffnen, Neu laden. Nicht passende Aktionen sind ausgegraut. |
| 9 | **Orte** | Persönlicher Ordner und die Benutzerordner des Systems (unter Linux aus `user-dirs.dirs`, also in Ihrer Sprache), dazu der Papierkorb. |
| 10 | **Laufwerke** | Systemplatte, eingesteckte USB-Sticks und Festplatten mit Füllstandsbalken. Das ⏏-Symbol wirft den Datenträger sicher aus. |
| 11 | **Netzwerk** | Netzwerk durchsuchen, eingebundene Freigaben (mit ⏏ zum Trennen), gespeicherte Server und *Mit Server verbinden*. |
| 12 | **Cloud** | Ihre OneDrive- und Google-Drive-Konten sowie *Cloud-Konto hinzufügen*. |
| 13 | **Lesezeichen** | Ihre Lesezeichen und die von GNOME/Nautilus (GTK-Lesezeichen). Neue mit **Strg + D**. |
| 14 | **Tab-Leiste** | Jeder Tab ist ein eigener Ort. **+** öffnet einen neuen Tab, Tabs lassen sich mit der Maus umsortieren. |
| 15 | **Spaltenköpfe** | Klick sortiert nach Name, Größe, Typ oder Datum, ein zweiter Klick dreht die Reihenfolge um. |
| 16 | **Auswahl** | Ausgewählte Einträge sind in der Akzentfarbe hinterlegt. |
| 17 | **Statuszeile** | Auswahl und Größe, Inhalt der Zwischenablage (blauer Chip), Meldungen und bei Kopieraktionen ein Fortschrittsbalken. |
| 18 | **Freier Speicher** | Belegung des Laufwerks, auf dem der aktuelle Ordner liegt. |

Die Titelleiste ist Teil des Fensters (wie bei GNOME-Apps). Sie lässt sich ziehen, ein Doppelklick maximiert, ein Rechtsklick öffnet das Fenstermenü. Die Fensterknöpfe folgen Ihrer GNOME-Einstellung (`button-layout`), stehen also z. B. links, wenn Sie das so eingestellt haben. Wer lieber die Titelleiste des Systems möchte, startet mit der Umgebungsvariable `VO_SYSTEM_TITLEBAR=1`.

## Erscheinungsbild und Akzentfarben

![Helles Erscheinungsbild](images/02-explorer-hell.png)

Nach der Installation trägt Dateinacht das **Tafkardarso**-Design: nachtblauer Grund, Cyan und Blau als Leitfarben, Violett für Akzente, abgeschrägte Ecken. In den [Einstellungen](#einstellungen) unter *Darstellung* gibt es vier Möglichkeiten:

| Darstellung | Wirkung |
|---|---|
| **Tafkardarso** | Das Hausdesign, unabhängig von den Systemfarben. Standard. |
| **wie System** | Folgt Hell/Dunkel und der Akzentfarbe des Systems. |
| **Hell** | Immer hell, Akzentfarbe frei wählbar. |
| **Dunkel** | Immer dunkel, Akzentfarbe frei wählbar. |

![Dunkles Erscheinungsbild](images/02b-explorer-dunkel.png)

Mit *wie System* liest Dateinacht unter GNOME `color-scheme` und die **Akzentfarbe** aus den GNOME-Einstellungen, unter Windows den App-Modus und die Akzentfarbe aus der Registry, unter macOS das Erscheinungsbild. Ändern Sie die Systemeinstellung, passt sich das Fenster beim nächsten Fokuswechsel an.

Eine eigene Akzentfarbe wählen Sie ebenfalls in den Einstellungen:

![Alle Akzentfarben](images/akzentfarben.png)

## Navigieren und Tabs

* **Doppelklick** öffnet einen Ordner oder eine Datei mit dem Standardprogramm. Mit *Mit Einfachklick öffnen* in den Einstellungen reicht ein Klick.
* **Mittlere Maustaste** auf einem Ordner öffnet ihn in einem neuen Tab.
* **Tippen** springt zum ersten Eintrag, der mit den getippten Buchstaben beginnt.
* **Strg + T** öffnet einen neuen Tab, **Strg + W** schließt ihn, **Strg + Tab** / **Strg + Umschalt + Tab** wechseln.
* Die Tabs werden beim Beenden gespeichert und beim nächsten Start wiederhergestellt.

## Geteilte Ansicht

![Geteilte Ansicht mit zwei Bereichen](images/03-geteilt-markiert.png)

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Schalter Geteilte Ansicht** | Ein- und ausschalten (**F3**). |
| 2 | **Tabs links** | Jeder Bereich hat eigene Tabs. Der aktive Bereich ist an der farbigen Linie zu erkennen. |
| 3 | **Pfadleiste je Bereich** | In der geteilten Ansicht hat jeder Bereich seine eigene Pfadleiste. |
| 4 | **Tabs und Pfad rechts** | Der zweite Bereich. |
| 5 | **Rechter Bereich** | Ein Klick macht ihn zum aktiven Bereich. Symbolleiste und Tastenkürzel wirken immer auf den aktiven Bereich. |
| 6 | **Linker Bereich** | Ziehen Sie Dateien von einem Bereich in den anderen, werden sie kopiert. Mit gedrückter **Umschalt**-Taste werden sie verschoben. |

Das ist das bewährte Quelle/Ziel-Prinzip in moderner Form: Die QuickButtons *Kopieren* und *Verschieben* arbeiten vom aktiven Bereich in den anderen.

## Dateien auswählen und bearbeiten

| Aktion | So geht's |
|---|---|
| Auswählen | Klick. **Strg + Klick** fügt hinzu, **Umschalt + Klick** wählt einen Bereich, **Strg + A** alles. |
| Kopieren / Ausschneiden / Einfügen | **Strg + C / X / V**. Das funktioniert auch zwischen Tabs, Fenstern, Netzwerkfreigaben und der Cloud. |
| Umbenennen | **F2**. Bei mehreren Einträgen gibt es ein Muster: `*` steht für den alten Namen, `#` für eine laufende Nummer (bei Bedarf mit führenden Nullen). Aus `Urlaub-#` wird `Urlaub-01.jpg`, `Urlaub-02.jpg` … |
| In den Papierkorb | **Entf**. Unter Linux über den System-Papierkorb (`gio trash`), unter Windows den Papierkorb, unter macOS den Finder-Papierkorb. |
| Endgültig löschen | **Umschalt + Entf** (mit Sicherheitsabfrage). |
| Neuer Ordner | **Strg + Umschalt + N** |
| Eigenschaften | **Strg + I** |
| Komprimieren / Entpacken | Rechtsklick › *Komprimieren (ZIP)* bzw. bei Archiven *Hier entpacken* (ZIP, TAR, TAR.GZ, TAR.BZ2, TAR.XZ). |
| Ziehen und Ablegen | Auf Ordner, Tabs, Seitenleisten-Einträge oder in den anderen Bereich. |

### Kontextmenüs

| | |
|---|---|
| ![Kontextmenü einer Datei](images/10-kontextmenue.png) | ![Kontextmenü im freien Bereich](images/10b-kontextmenue-leer.png) |
| **Rechtsklick auf einen Eintrag**: Öffnen, *Öffnen mit …*, in neuem Tab öffnen (bei Ordnern), Ausschneiden, Kopieren, Umbenennen, Duplizieren, Komprimieren, Pfad kopieren, Papierkorb, endgültig löschen, Eigenschaften. Rechts stehen jeweils die Tastenkürzel. | **Rechtsklick in den freien Bereich**: Neuer Ordner, Einfügen, Alles auswählen, Lesezeichen setzen, Terminal hier öffnen, Sortieren, versteckte Dateien, Neu laden. |

### Eigenschaften

![Eigenschaften eines Ordners](images/11-eigenschaften.png)

Zeigt Größe (bei Ordnern rekursiv berechnet), Inhalt, Pfad, Änderungs- und Zugriffsdatum, Rechte und den freien Speicher des Laufwerks.

## Suchen

![Suche im persönlichen Ordner](images/12-suche.png)

**Strg + F** oder die Lupe ersetzt die Pfadleiste durch ein Suchfeld. Dateinacht durchsucht den aktuellen Ordner **mit allen Unterordnern** und zeigt die Treffer, während die Suche läuft. Die zusätzliche Spalte **Ort** zeigt, wo ein Treffer liegt. Ein Doppelklick öffnet den Treffer. **Esc** beendet die Suche. Groß- und Kleinschreibung spielen keine Rolle, `*` und `?` sind als Platzhalter erlaubt.

## Laufwerke und Wechseldatenträger

![USB-Stick in der Kachelansicht](images/18-usb-stick.png)

Unter **Laufwerke** erscheinen automatisch:

* **Linux:** interne Partitionen und alle Wechseldatenträger (über `lsblk` und udisks), eingehängt unter `/media` oder `/run/media`. Noch nicht eingehängte Datenträger hängt ein Klick ein (`udisksctl mount`), ⏏ hängt aus und schaltet den Stick ab.
* **Windows:** alle Laufwerksbuchstaben inklusive Netzlaufwerke. ⏏ wirft USB-Medien aus.
* **macOS:** alle Volumes unter `/Volumes`. ⏏ über `diskutil eject`.

Die Liste aktualisiert sich alle paar Sekunden. Ein eingesteckter Stick erscheint also von selbst. Der Balken zeigt die Belegung, ab 75 % wird er gelb, ab 90 % rot.

## Netzwerk: NAS, Arbeitsgruppen und Domänen

![Netzwerk-Scanner mit erkannten Geräten](images/04-netzwerk-markiert.png)

Ein Klick auf **Netzwerk durchsuchen** in der Seitenleiste öffnet die Netzwerkansicht. Der Scan startet automatisch:

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Mit Server verbinden** | Öffnet den Verbindungsdialog, siehe nächstes Kapitel. |
| 2 | **Netzwerk scannen** | Startet den Scan neu. Er dauert je nach Netz 5–20 Sekunden. |
| 3 | **Erkannte Domäne** | Ist der Rechner Mitglied einer Windows- oder Samba-Domäne (oder findet der Scanner einen Domänencontroller), steht hier der Domänenname mit allen Domänencontrollern. |
| 4 | **NAS & Speicher** | Geräte mit Dateifreigaben und typischen NAS-Diensten (Synology-/QNAP-Weboberfläche, NFS). |
| 5 | **Domäne …** | Alle Rechner, die der Domäne angehören, gruppiert nach Domänenname. |
| 6 | **Arbeitsgruppe …** | Windows-Arbeitsgruppen, gruppiert nach Namen (z. B. `WORKGROUP`, `HEIMNETZ`). |
| 7 | **Weitere Geräte / Drucker** | Linux-Server, Raspberry Pi, Drucker und andere Geräte. |
| 8 | **Netzwerk** in der Seitenleiste | Der Einstieg in diese Ansicht. |

Jede Karte zeigt Name, Adresse, erkannten Typ und **Dienste als Chips** (SMB, NFS, SFTP, FTP, WebDAV, HTTP, RDP …). Ein Klick auf die Karte öffnet die Freigaben des Geräts, ein Rechtsklick bietet *Öffnen*, *Mit SFTP öffnen*, *Weboberfläche öffnen* und *Server merken*.

![Scan läuft](images/04a-netzwerk-scan.png)

**So arbeitet der Scanner.** Er kombiniert mehrere Verfahren, damit wirklich alles gefunden wird, auch ohne installierte Zusatzpakete:

* **Portscan** des lokalen Netzes (/24) auf die Dienste SMB (445/139), NFS, SSH, FTP, WebDAV, HTTP(S), RDP, Kerberos/LDAP und Druckerports,
* **NetBIOS-Namensabfrage** (UDP 137) für Rechnernamen, Arbeitsgruppe, Domäne und Master-Browser,
* **mDNS/Bonjour** (`_smb._tcp`, `_sftp-ssh._tcp`, `_nfs._tcp`, `_ipp._tcp` …) für Geräte, die sich selbst ankündigen,
* **DNS-SRV-Abfragen** (`_ldap._tcp.dc._msdcs.<Domäne>`) zum Finden der Domänencontroller,
* **Reverse-DNS** für Rechnernamen.

Weitere Netze (z. B. ein VPN oder ein zweites VLAN) scannen Sie, indem Sie Dateinacht mit `VO_SCAN_NETS=192.168.10.0/24,10.0.0.0/24` starten. Mit `VO_DOMAIN=firma.local` geben Sie eine Domäne vor.

### Freigaben öffnen

![Freigaben eines NAS](images/05-freigaben.png)

Ein Klick auf ein Gerät listet seine Freigaben. Ein Doppelklick auf eine Freigabe bindet sie ein. Ist eine Anmeldung nötig, erscheint der Anmeldedialog:

| | |
|---|---|
| ![Anmeldung an einer Freigabe](images/08-anmeldung.png) | ![Eingebundene Freigabe Backup](images/08b-backup.png) |
| Benutzername, **Domäne bzw. Arbeitsgruppe** und Passwort. Für Gastzugriff lassen Sie das Feld leer. | Danach erscheint die Freigabe wie ein Ordner und unter *Netzwerk* in der Seitenleiste mit ⏏ zum Trennen. |

![Bilder direkt vom NAS](images/06-freigabe-fotos-markiert.png)

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Pfadleiste** | Zeigt *Netzwerk › Gerät › Freigabe*, auch wenn die Freigabe technisch über einen lokalen Pfad eingebunden ist. |
| 2 | **Tab** | Der Tab trägt den Namen der Freigabe und des Geräts. |
| 3 | **Eingebundene Freigabe** | Bleibt verbunden, bis Sie auf ⏏ klicken. |
| 4 | **Inhalt** | Vorschaubilder, Kopieren, Ziehen und Ablegen funktionieren wie bei lokalen Ordnern. |

Technisch nutzt Dateinacht unter **Linux** GVfs (`gio mount`, wie Nautilus), unter **Windows** UNC-Pfade und `net use`, unter **macOS** `mount volume`. Freigaben, die Nautilus bereits eingebunden hat, erscheinen automatisch.

## Mit einem Server verbinden

![Mit Server verbinden](images/07-server-verbinden.png)

Über **Mit Server verbinden …** (Seitenleiste, Netzwerkansicht oder Hauptmenü) erreichen Sie jeden Server direkt, auch im Internet:

| Protokoll | Adresse | Beispiel |
|---|---|---|
| SMB / Windows | `smb://server/freigabe` | `smb://nas/daten` |
| SFTP / SSH | `sftp://benutzer@server/pfad` | `sftp://daniel@raspberrypi/` |
| FTP | `ftp://server/` | `ftp://ftp.example.org/pub` |
| WebDAV (z. B. Nextcloud) | `davs://server/pfad` | `davs://cloud.example.org/remote.php/dav/files/ich` |
| NFS | `nfs://server/export` | `nfs://nas/volume1/medien` |

Mit **Server merken** steht er dauerhaft in der Seitenleiste. Sie können eine solche Adresse auch direkt in die Pfadleiste tippen (**Strg + L**).

## Cloud: OneDrive und Google Drive

![Cloud-Konto hinzufügen](images/09-cloud.png)

Dateinacht spricht direkt mit **Microsoft Graph** (OneDrive privat, Arbeit und Schule) und der **Google-Drive-API**. Sie brauchen keinen Sync-Client und keine Zusatzsoftware.

1. *Cloud-Konto hinzufügen …* in der Seitenleiste.
2. **Microsoft OneDrive**: Dateinacht zeigt einen Code und öffnet `microsoft.com/devicelogin`. Code eingeben, anmelden, fertig.
3. **Google Drive**: Der Browser öffnet die Google-Anmeldung. Nach der Freigabe kehrt er automatisch zurück.

Danach erscheint das Konto unter **Cloud** mit Belegungsbalken. Sie können Ordner durchsuchen, Dateien öffnen (sie werden dafür kurz heruntergeladen; Google-Dokumente, -Tabellen und -Präsentationen als Office-Dateien), hochladen, auch per Ziehen und Ablegen, und herunterladen. Anlegen, Umbenennen und Löschen gehen ebenso. Google verschiebt Gelöschtes in den Drive-Papierkorb.

**Lokale Sync-Ordner** (OneDrive-Client unter Windows/macOS, Google Drive für Desktop, `~/OneDrive`, `~/Google Drive`, `CloudStorage`) erkennt Dateinacht zusätzlich und zeigt sie ebenfalls unter *Cloud*.

> **Wichtig:** Microsoft und Google verlangen für jede App eine eigene Registrierung (Client-ID). Wie Sie diese in fünf Minuten kostenlos anlegen und in den Einstellungen eintragen, steht in [CLOUD.md](CLOUD.md). Ist beim Bauen eine Client-ID hinterlegt (Repository-Variablen `VO_MS_CLIENT_ID`, `VO_GOOGLE_CLIENT_ID`), ist das Feld bereits ausgefüllt.

Die Zugangsdaten (Tokens) liegen nur auf Ihrem Rechner in `cloud-accounts.json` im Konfigurationsordner (nur für Sie lesbar). Passwörter speichert Dateinacht nie.

### GNOME-Online-Konten, Handys und Kameras

![Google Drive aus den GNOME-Online-Konten, Handy und Kamera in der Seitenleiste](images/20-online-konten-markiert.png)

Unter Linux nutzt Dateinacht **alles, was GNOME über GVfs bereitstellt**, genau wie GNOME Files (Nautilus):

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Pfadleiste mit echten Namen** | Google Drive speichert Dateien intern unter IDs. Dateinacht zeigt trotzdem die richtigen Ordnernamen, z. B. *Google Drive › Meine Ablage › Fotos 2026*. |
| 2 | **Inhalt** | Öffnen, Kopieren in beide Richtungen, Ziehen und Ablegen, Neuer Ordner, Umbenennen und Löschen funktionieren wie bei lokalen Ordnern. Google-Dokumente, -Tabellen und -Präsentationen erscheinen mit passendem Symbol. |
| 3 | **Handys und Kameras** | Android-Handys (MTP), iPhone/iPad (AFC) und Digitalkameras (PTP) erscheinen unter *Laufwerke*, sobald sie eingesteckt sind. Ein Klick hängt sie ein, ⏏ wirft sie aus. Auf dem Handy vorher „Dateiübertragung“ wählen bzw. dem Computer auf dem iPhone vertrauen. |
| 4 | **GVfs-Freigaben** | Alles, was GVfs eingehängt hat – auch von Nautilus oder anderen Programmen – steht unter *Netzwerk*: SMB, SFTP, FTP, WebDAV, NFS, AFP. |
| 5 | **Online-Konto, eingehängt** | Konten aus *GNOME-Einstellungen › Online-Konten* mit eingeschaltetem *Dateien*-Schalter: Google, Microsoft 365 (OneDrive), Nextcloud, ownCloud und WebDAV. Unter dem Namen steht das Konto. |
| 6 | **Online-Konto, nicht eingehängt** | Ein Klick hängt es ein, die Anmeldung übernimmt GNOME (kein Passwort, keine Client-ID nötig). |

![Cloud-Konto hinzufügen mit GNOME-Online-Konten](images/21-cloud-dialog.png)

**Neues Online-Konto:** *Cloud-Konto hinzufügen › GNOME-Online-Konten* öffnet direkt die GNOME-Einstellungen. Ein dort angemeldetes Konto erscheint nach wenigen Sekunden in der Seitenleiste.

**Welche Variante nehmen?** Unter GNOME sind die Online-Konten der einfachste Weg: keine App-Registrierung, das Konto teilen sich alle GNOME-Programme. Die direkte Anbindung (vorheriger Abschnitt) brauchen Sie unter Windows, macOS, Android, iOS und auf Linux-Desktops ohne GNOME-Online-Konten.

Alle GVfs-Adressen lassen sich auch direkt in die Pfadleiste tippen (**Strg + L**): `google-drive://ich@gmail.com/`, `onedrive://…`, `mtp://…`, `afc://…`, `gphoto2://…`, `davs://…`, `admin:///etc` und so weiter. Läuft der GVfs-FUSE-Dienst nicht (`gvfsd-fuse`), arbeitet Dateinacht automatisch direkt über GIO weiter.

## QuickButtons im modernen Layout

![QuickButtons unter der Dateiliste](images/15-quickbuttons.png)

Die frei belegbare Buttonbank gibt es auch im modernen Layout. Sie schalten sie im Hauptmenü mit *QuickButtons einblenden* oder in den Einstellungen ein. Sie liegt unter der Dateiliste, die Reiter links wechseln zwischen den Bänken.

* **Linksklick** führt die erste Funktion aus, **Rechtsklick** die zweite.
* Bearbeiten über das Stift-Symbol rechts oder *Hauptmenü › Buttons bearbeiten*. Der Editor, die **Vorlagen** und die **Befehle mit Platzhaltern** sind dieselben wie im klassischen Layout, siehe [Knöpfe selbst gestalten](#knöpfe-selbst-gestalten), [Vorlagen](#vorlagen) und [Eigene Befehle mit Platzhaltern](#eigene-befehle-mit-platzhaltern).
* In der geteilten Ansicht ist der aktive Bereich die **Quelle** und der andere das **Ziel**.

## Hauptmenü

![Das Hauptmenü](images/13-hauptmenue.png)

| Eintrag | Funktion |
|---|---|
| Neues Fenster / Neuer Tab | Weiteres Fenster bzw. Tab am aktuellen Ort. |
| Mit Server verbinden … | Siehe oben. |
| Cloud-Konto hinzufügen … | Siehe oben. |
| Symbolleiste / QuickButtons / Versteckte Dateien | Ein- und ausblenden. |
| Klassisches Zwei-Listen-Layout | Wechselt in das Amiga-Layout. Zurück geht es dort mit dem Knopf *Modern* in der Titelleiste. |
| Buttons bearbeiten | Öffnet den Button-Editor. |
| Einstellungen | **Strg + ,** |
| Tastenkürzel | Übersicht aller Kürzel (siehe unten). |
| Über Dateinacht | Version und Lizenz. |

## Einstellungen

![Einstellungen](images/17-einstellungen-markiert.png)

| Nr. | Einstellung | Beschreibung |
|----:|---|---|
| 1 | **Layout** | *Modernes Explorer-Layout* oder *Klassisches Zwei-Listen-Layout*. |
| 2 | **Darstellung** | *Tafkardarso*, *wie System*, *Hell* oder *Dunkel*, siehe [Erscheinungsbild](#erscheinungsbild-und-akzentfarben). |
| 3 | **Akzentfarbe** | Der bunte Kreis bedeutet: Akzentfarbe des Systems. Daneben stehen die GNOME-Akzentfarben zur Auswahl. |
| 4 | **Ansicht** | Seitenleiste, Symbolleiste, geteilte Ansicht, QuickButtons, Kachelansicht, Einfachklick und Größe der Kacheln (48–256 px; in der Kachelansicht auch mit **Strg + +/-**). |
| 5 | **System-Integration** | Standard-Dateimanager festlegen oder zurücksetzen, siehe [GNOME Dateien ersetzen](#gnome-dateien-ersetzen). |
| 6 | **Aktualisierungen** | Automatische Updates ein- und ausschalten, sofort prüfen, siehe [Automatische Updates](#automatische-updates). |
| 7 | **Cloud-Konten** | Konten hinzufügen und entfernen, Client-IDs für Microsoft und Google eintragen. |
| 8 | **Optik – klassisches Layout** | Retro-Themes, Röhreneffekt usw. für das klassische Layout. Darunter folgen Sprache, Listen, Verhalten und Konfiguration (Export/Import). |

![Einstellungen im hellen Erscheinungsbild](images/17b-einstellungen-hell.png)

## GNOME Dateien ersetzen

Dateinacht kann GNOME Dateien (Nautilus) im Alltag vollständig ersetzen. GNOME Dateien wird dabei **nicht** entfernt, es ist nur nicht mehr der Standard und lässt sich jederzeit zurückholen.

### Installieren

Am schnellsten geht es mit dem Installer, der die passende Paketart selbst wählt (`.deb` auf Debian/Ubuntu/Mint, `.rpm` auf Fedora/openSUSE, sonst das portable Archiv im Benutzerordner):

```bash
curl -fsSL \
  https://github.com/dhartmann1979/VerzeichnisOpus/releases/latest/download/install.sh \
  | sh -s -- --default
```

`--default` macht Dateinacht gleich zum Standard-Dateimanager. Weitere Möglichkeiten (nur für den eigenen Benutzer ohne `sudo`, Arch-Paket, Deinstallation) stehen in der [Installationsanleitung](INSTALLATION.md#linux).

### Die Frage beim ersten Start

![Frage beim ersten Start unter Linux](images/25-standard-frage-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Frage beim ersten Start** | Erscheint unter Linux genau einmal, wenn Dateinacht noch nicht Standard ist. |
| 2 | **Ja, ersetzen** | Ordner vom Schreibtisch, aus dem Dock, aus *xdg-open* und *„Im Ordner anzeigen“* (Firefox, Chrome, Thunderbird, Downloads …) öffnen ab sofort Dateinacht. *Nicht jetzt* fragt nicht wieder; die Einstellung geht später unter *Einstellungen*. |

### Was dabei geschieht

* Ordner (`inode/directory`) und gespeicherte Suchen werden per `xdg-mime` mit Dateinacht verknüpft.
* Ein D-Bus-Dienst `org.freedesktop.FileManager1` wird unter `~/.local/share/dbus-1/services/` eingetragen. Er hat Vorrang vor dem von Nautilus. Dadurch startet *„Im Ordner anzeigen“* Dateinacht auch dann, wenn es gerade nicht läuft, und öffnet genau den richtigen Ordner in einem neuen Tab. Läuft Dateinacht schon, kommt das Fenster nach vorne.
* Nichts wird gelöscht und nichts systemweit verändert; alles liegt im eigenen Benutzerordner.

### In den Einstellungen

![System-Integration in den Einstellungen](images/26-einstellungen-standard-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Übernehmen** | Dateinacht als Standard-Dateimanager festlegen (wie *Ja, ersetzen*). |
| 2 | **Zurücksetzen** | Gibt die Rolle an GNOME Dateien zurück (oder an Dolphin, Thunar, Nemo, PCManFM, falls kein Nautilus da ist) und entfernt den D-Bus-Eintrag. |

Im Terminal geht beides auch ohne Fenster:

```bash
dateinacht --set-default      # GNOME Dateien ersetzen
dateinacht --unset-default    # zurück zu GNOME Dateien
```

### Was GNOME Dateien kann, kann Dateinacht auch

**Zuletzt verwendet.** Ganz oben in der Seitenleiste stehen dieselben zuletzt benutzten Dateien wie in GNOME Dateien. Sie kommen aus der gemeinsamen Liste `~/.local/share/recently-used.xbel`, in die alle GTK-Programme eintragen (LibreOffice, Texteditor, Bildbetrachter …).

![Zuletzt verwendet](images/22-zuletzt-verwendet-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Zuletzt verwendet** | Der Ort in der Seitenleiste. |
| 2 | **Liste** | Neueste zuerst; Doppelklick öffnet die Datei, Kopieren, Ziehen und *Im Ordner anzeigen* gehen wie überall. Nicht mehr vorhandene Dateien werden ausgeblendet. |

**Vorschaubilder für PDF, Videos und Office.** In der Kachelansicht zeigt Dateinacht nicht nur Fotos, sondern auch die Vorschauen, die GNOME bereits angelegt hat (`~/.cache/thumbnails`). Fehlt eine, erzeugt Dateinacht sie mit denselben Thumbnailern wie GNOME Dateien (`/usr/share/thumbnailers`, z. B. Evince für PDF, Totem/ffmpegthumbnailer für Videos, LibreOffice, Schriften, RAW-Fotos). Beide Programme teilen sich den Vorschau-Speicher.

![Vorschaubilder](images/23-vorschaubilder-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1, 2 | **PDF-Vorschau** | Die erste Seite des Dokuments als Blatt mit Schatten. |

**Neues Dokument aus Vorlagen.** Alles, was im Ordner *Vorlagen* (`~/Vorlagen` bzw. `~/Templates`) liegt, erscheint im Kontextmenü der freien Fläche als *Neues Dokument: …* – genau wie in GNOME Dateien. Die Kopie bekommt den Namen der Vorlage und wird gleich ausgewählt; gibt es den Namen schon, wird „(2)“ angehängt.

![Neues Dokument aus einer Vorlage](images/24-neues-dokument-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Neues Dokument** | Eine Zeile je Vorlage (bis zu zwölf). Eigene Vorlagen einfach in den Ordner *Vorlagen* legen. |

Außerdem wie gewohnt: GNOME-Online-Konten, Handys, Kameras und Netzwerk über GVfs, Papierkorb des Systems, Lesezeichen, Wechseldatenträger auswerfen, Tabs, Suche und *Terminal hier öffnen*.

### Windows und macOS

* **Windows:** Der Installer trägt *„Mit Dateinacht öffnen“* in das Kontextmenü von Ordnern, Laufwerken und Ordnerhintergründen ein. Die optionale Komponente *Als Standard für Ordner* macht Dateinacht zum Standard beim Doppelklick auf Ordner. Das geht auch später über *Einstellungen › Übernehmen*. Die Taskleiste und Systemdialoge bleiben beim Windows-Explorer.
* **macOS:** Der Finder lässt sich nicht ersetzen. Dateinacht kann aber per Dock, Spotlight oder `open -a Dateinacht <Ordner>` gestartet werden.

## Automatische Updates

Dateinacht sucht **beim Start** und danach **zu jeder vollen Stunde** auf GitHub nach einer neuen Version. Gibt es eine, lädt es im Hintergrund genau die Datei, die zu Ihrer Installation passt, und prüft sie gegen die SHA256-Prüfsumme aus demselben Release (`SHA256SUMS`). Stimmt die Prüfsumme nicht, wird der Download verworfen. Erst danach fragt das Programm:

![Update ist bereit](images/27-update-dialog-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Update-Dialog** | Erscheint einmal je neuer Version, sobald die Datei geladen und geprüft ist. |
| 2 | **Aktualisieren** | Installiert die neue Version und startet Dateinacht neu. Offene Tabs kommen wieder. *Später* lässt alles, wie es ist; das Update wartet in den Einstellungen. |

Wie installiert wird, hängt davon ab, wie Dateinacht installiert ist:

| Installation | Was beim Aktualisieren passiert |
|---|---|
| **AppImage** | Die AppImage-Datei wird durch die neue ersetzt, Neustart. |
| **Linux portabel** (`install.sh` im Benutzerordner, tar.gz) | Der Programmordner wird ausgetauscht, Neustart. Kein Passwort nötig. |
| **Linux .deb / .rpm** | Das neue Paket wird über `pkexec` installiert. GNOME fragt dafür einmal nach Ihrem Passwort. |
| **Arch (PKGBUILD)** | Hinweis mit Link zur Release-Seite; neu bauen mit `makepkg -si`. |
| **Windows Setup** | Nach dem Beenden läuft der Installer still mit; Windows fragt per Benutzerkontensteuerung nach. Danach startet Dateinacht neu. |
| **Windows portabel (ZIP)** | Der Ordner wird nach dem Beenden überschrieben, Neustart. |
| **macOS** | Das neue DMG wird geöffnet: Dateinacht in *Programme* ziehen. |
| **Android** | Der System-Installer zeigt das Update. Beim ersten Mal muss *Unbekannte Apps installieren* für Dateinacht erlaubt werden. Android prüft selbst, dass das Update mit demselben Schlüssel signiert ist. |
| **iPhone/iPad** | Hinweis mit Link zur Release-Seite (Sideloading). |

![Aktualisierungen in den Einstellungen](images/28-update-einstellungen-markiert.png)

| Nr. | Element | Bedeutung |
|---|---|---|
| 1 | **Automatisch aktualisieren** | Schaltet die stündliche Suche und das Laden im Hintergrund ein oder aus. |
| 2 | **Stand** | Installierte Version, letzte Prüfung, Fortschritt beim Laden oder „Version … ist bereit“. |
| 3 | **Jetzt prüfen / Aktualisieren** | Sucht sofort nach einem Update bzw. installiert ein bereits geprüftes. |

Datenschutz: Bei der Prüfung fragt Dateinacht nur die öffentliche GitHub-Adresse `api.github.com/repos/dhartmann1979/VerzeichnisOpus/releases/latest` ab. Es werden keine Daten über Sie oder Ihre Dateien übertragen. Mit `VO_NO_UPDATE=1` lässt sich die Suche zusätzlich ganz abschalten, etwa für verwaltete Rechner.

## Handy und Tablet

| | |
|---|---|
| ![Mobile Ansicht](images/19-mobil-markiert.png) | ![Mobile Ansicht hell](images/19b-mobil-hell.png) |

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Menü** | Öffnet die Seitenleiste als Schublade mit Orten, Laufwerken, Netzwerk, Cloud und Lesezeichen. |
| 2 | **Pfadleiste** | Wie am Desktop; wird bei langen Pfaden von links gekürzt. |
| 3 | **Suche** | Rekursive Suche. |
| 4 | **Mehr** | Hauptmenü. |
| 5 | **Tabs** | Auch auf dem Handy gibt es Tabs. |
| 6 | **Inhalt** | Tippen öffnet, langes Drücken wählt aus und öffnet das Kontextmenü. |
| 7 | **Untere Leiste** | Übergeordneter Ordner, Neuer Ordner, Einfügen, Ansicht wechseln. |

**Android:** Beim ersten Start fragt Dateinacht nach der Berechtigung *Zugriff auf alle Dateien*. Ohne sie sieht die App nur ihren eigenen Speicher. SD-Karten und USB-OTG-Sticks erscheinen unter *Laufwerke*.

**iOS/iPadOS:** Apple erlaubt Apps nur den Zugriff auf ihren eigenen Bereich. Dateinacht startet im Dokumente-Ordner der App. Dieser erscheint in der *Dateien*-App unter „Auf meinem iPhone › Dateinacht“. Cloud-Konten funktionieren auf beiden Plattformen.

## Tastenkürzel

![Tastenkürzel-Übersicht](images/14-tastenkuerzel.png)

Auf dem Mac gilt **⌘** statt **Strg**.

| Taste | Funktion |
|---|---|
| **Strg + T / Strg + W** | Neuer Tab / Tab schließen |
| **Strg + Tab / Strg + Umschalt + Tab** | Nächster / vorheriger Tab |
| **Strg + L** | Pfad eingeben |
| **Strg + F** | Suchen |
| **Alt + ← / → / ↑**, **Rücktaste** | Zurück / Vor / Übergeordneter Ordner |
| **Strg + C / X / V** | Kopieren / Ausschneiden / Einfügen |
| **Strg + A** | Alles auswählen |
| **Strg + Umschalt + N** | Neuer Ordner |
| **F2** | Umbenennen |
| **Entf / Umschalt + Entf** | Papierkorb / Endgültig löschen |
| **Strg + I** | Eigenschaften |
| **Strg + D** | Lesezeichen setzen |
| **Strg + H** | Versteckte Dateien ein/aus |
| **Strg + 1 / Strg + 2** | Liste / Kacheln |
| **Strg + + / Strg + -** | Kacheln größer / kleiner |
| **F3** | Geteilte Ansicht ein/aus |
| **F4** | Terminal hier öffnen |
| **F5 / Strg + R** | Neu laden |
| **F9** | Seitenleiste ein/aus |
| **Strg + ,** | Einstellungen |
| **Esc** | Auswahl aufheben, Suche/Pfadeingabe beenden oder laufende Aktion abbrechen |

---

## Klassisches Zwei-Listen-Layout

![Das klassische Layout mit Retro-Theme](images/16-klassisch.png)

Für Nostalgiker und Power-User gibt es ein Layout im Stil der Amiga-Zeit: zwei Listen als **Quelle** und **Ziel**, eine Mittelleiste und darunter die Buttonbank. Sie schalten es über *Hauptmenü › Klassisches Zwei-Listen-Layout* oder *Einstellungen › Layout* ein. Zurück geht es mit dem Knopf *Modern* in der Titelleiste.

### Das klassische Hauptfenster

![Das Hauptfenster mit nummerierten Bereichen](images/klassisch/01-hauptfenster-markiert.png)

| Nr. | Bereich | Was es tut |
|----:|---------|------------|
| 1 | **Titelleiste** | Programmname und Version. |
| 2 | **Werkzeugleiste** | Laufwerke und Orte · Theme wechseln · Buttons bearbeiten · Einstellungen · Über. |
| 3 | **QUELLE-Schild** | Zeigt, welche Liste gerade die Quelle ist (grün). Ein Klick darauf macht diese Liste zur Quelle. |
| 4 | **Zurück / Eltern** | ← springt zum zuletzt besuchten Verzeichnis, ↑ eine Ebene höher. |
| 5 | **Pfadzeile** | Zeigt den aktuellen Pfad. Hier können Sie einen Pfad eintippen und mit Enter öffnen, `~` steht für den persönlichen Ordner. |
| 6 | **Spaltenköpfe** | Klick sortiert nach Name, Größe oder Datum, ein zweiter Klick kehrt die Reihenfolge um (▲/▼). |
| 7 | **Dateiliste** | Verzeichnisse stehen oben und sind farbig. Ausgewählte Einträge sind hinterlegt. |
| 8 | **Listen-Status** | Anzahl ausgewählter Verzeichnisse und Dateien sowie deren Größe. |
| 9 | **Mittelleiste** | Schnellzugriff: Kopieren →, Verschieben », Tauschen, Spiegeln (=), Eltern, Wurzel (/), Home (~), Neu lesen, Alle (A), Keine (N), Umkehren (T) und unten versteckte Dateien ein/aus. Die Pfeile zeigen immer von der Quelle zum Ziel. |
| 10 | **ZIEL-Schild** | Die andere Liste ist das Ziel (rot). |
| 11 | **Bank-Reiter** | Wechselt zwischen mehreren Buttonbänken. |
| 12 | **Buttonbank** | Ihre QuickButtons. Linksklick führt die erste Funktion aus, Rechtsklick (bzw. langes Drücken) die zweite. |
| 13 | **Statuszeile** | Meldungen und – bei Kopieraktionen – ein Fortschrittsbalken mit Abbrechen-Knopf. |

### Quelle und Ziel

Wie beim Original gibt es immer genau eine **Quelle** und ein **Ziel**:

* Klicken Sie irgendwo in eine Liste, wird sie zur Quelle. Die andere wird automatisch zum Ziel.
* Die Taste **Tab** wechselt Quelle und Ziel.
* Befehle wie *Kopieren*, *Verschieben* oder *Löschen* arbeiten immer mit der **Auswahl in der Quelle** und schreiben ins **Ziel**.
* *Tauschen* vertauscht die Pfade der beiden Listen, *Spiegeln* öffnet den Quellpfad auch im Ziel.

**Ziehen und Ablegen** (Desktop): Ziehen Sie Dateien mit der Maus in die andere Liste, werden sie dorthin kopiert. Halten Sie dabei **Umschalt** gedrückt, werden sie verschoben.

### Dateien auswählen

| Aktion | Desktop | Handy / Tablet |
|---|---|---|
| Eintrag auswählen / abwählen | Einfachklick | Tippen auf eine Datei |
| Bereich auswählen | Umschalt + Klick | – |
| Verzeichnis öffnen | Doppelklick | Tippen auf ein Verzeichnis |
| Verzeichnis auswählen | Einfachklick | Langes Drücken |
| Datei öffnen | Doppelklick (Text → Betrachter, Bild → Bildbetrachter, sonst Standardprogramm) | Knopf „Lesen“ oder „Zeigen“ |
| Alles auswählen | Strg + A oder „A“ in der Mittelleiste | Knopf „Alle“ |
| Per Muster | Knopf „Muster“, z. B. `*.jpg` oder `*.txt;*.md` | gleich |

Wer lieber mit Einfachklick öffnet, schaltet in den Einstellungen *Doppelklick öffnet* aus.

### Die Buttonbank

Die Buttonbank ist das Herzstück. Jeder Knopf hat

* eine **Beschriftung** und optional einen **Tooltip**,
* eine **Linksklick-Funktion** (Tippen auf dem Handy),
* eine optionale **Rechtsklick-Funktion** (langes Drücken auf dem Handy),
* eigene **Farben** für Hintergrund und Schrift – oder die Farben des Themes.

Die Standardbank „Dateien“ legt zum Beispiel auf *Kopieren* links *Kopieren* und rechts *Kopieren als*, auf *Info* rechts *Größe* und auf *Lesen* rechts *Hex-Lesen*. Fahren Sie mit der Maus über einen Knopf, zeigt der Tooltip beide Funktionen.

Sie können beliebig viele Bänke anlegen und über die Reiter (11) oder den Befehl *Bank* (Strg + B) wechseln.

### Knöpfe selbst gestalten

Den Editor öffnen Sie über das Raster-Symbol in der Werkzeugleiste, den Befehl *Knöpfe edit.* oder per Rechtsklick auf *Einstellungen* in der Standardbank.

![Der Button-Editor](images/klassisch/03-editor-markiert.png)

| Nr. | Element | Beschreibung |
|----:|---------|--------------|
| 1 | **Vorlagen** | Öffnet die Vorlagen-Auswahl (siehe nächstes Kapitel). |
| 2 | **Bänke** | Bank wählen, mit **+** eine neue anlegen, mit dem Stift umbenennen, mit dem Papierkorb löschen. |
| 3 | **Bank-Vorschau** | So sieht die Bank später aus. Ein Klick wählt den Knopf zum Bearbeiten aus (gelber Rahmen). |
| 4 | **Knopf hinzufügen / Spalten** | Neuen Knopf anhängen, Anzahl der Spalten von 1 bis 16 einstellen. |
| 5 | **Beschriftung und Tooltip** | Text auf dem Knopf und der Hinweis beim Darüberfahren. |
| 6 | **Linksklick-Befehl** | Befehl aus der Liste wählen. Darunter steht, was er tut. Braucht der Befehl ein Argument (z. B. *Gehe zu* oder *Befehl*), erscheint ein Eingabefeld. |
| 7 | **Rechtsklick-Befehl** | Zweite Funktion. „—“ bedeutet: keine. |
| 8 | **Farben** | Hintergrund- und Schriftfarbe aus der Palette (klassische Amiga-Farben plus Neon-Töne) oder „Theme“ für die Theme-Farben. |
| 9 | **Vorschau** | Zeigt den Knopf live mit allen Änderungen. |
| 10 | **Anordnen** | Knopf nach links/rechts schieben, duplizieren oder löschen. |

Alle Änderungen werden sofort übernommen und automatisch gespeichert.

### Vorlagen

![Vorlagen für Buttonbänke](images/klassisch/04-vorlagen.png)

| Vorlage | Inhalt |
|---|---|
| **Klassisch (Amiga-Stil)** | Die bekannte bunte Bank mit 2 × 8 Knöpfen plus eine Bank „Extras“. |
| **Modern minimal** | Eine schlanke Reihe mit den wichtigsten Befehlen – ideal für Laptops. |
| **Power-User** | Klassisch plus eine Bank „Shell“ mit ZIP/LhA packen und entpacken, Git-Status, Git-Pull, Terminal und MD5. |
| **Mobil kompakt** | Große Knöpfe in vier Spalten für die Touch-Bedienung. |

Nach der Auswahl fragt Dateinacht, ob die Vorlage Ihre Bänke **ersetzen** oder **angehängt** werden soll. Angehängte Vorlagen lassen sich danach wie jede andere Bank bearbeiten.

### Eigene Befehle mit Platzhaltern

Mit dem Befehl **Befehl** (`shell`) führt ein Knopf ein beliebiges Kommando der System-Shell aus (Windows: `cmd`, sonst `/bin/sh`). Vor der Ausführung werden Platzhalter ersetzt:

| Platzhalter | Wird ersetzt durch |
|---|---|
| `{f}` | erste ausgewählte Datei mit vollem Pfad |
| `{F}` | alle ausgewählten Dateien mit Pfad, jeweils in Anführungszeichen |
| `{n}` | Name der ersten ausgewählten Datei |
| `{N}` | alle ausgewählten Namen, in Anführungszeichen |
| `{s}` | Pfad der Quelle |
| `{d}` | Pfad des Ziels |

Beispiele:

```text
cd "{s}" && zip -r "{d}/archiv.zip" {N}       Auswahl als ZIP ins Ziel packen
unzip -o "{f}" -d "{d}"                       ZIP ins Ziel entpacken
ffmpeg -i "{f}" "{d}/{n}.mp3"                 Video als MP3 ins Ziel
code "{s}"                                    Quelle in VS Code öffnen
```

Das Kommando läuft im Quellverzeichnis. Die Ausgabe erscheint anschließend in einem Fenster, beide Listen werden neu eingelesen. Shell-Befehle gibt es nur auf dem Desktop.

### Betrachter für Text, Hex und Bilder

| | |
|---|---|
| ![Textbetrachter](images/klassisch/07-text.png) | ![Hex-Betrachter](images/klassisch/08-hex.png) |
| **Lesen** zeigt Textdateien mit Zeilennummern. Text lässt sich markieren und kopieren. UTF-8 und Latin-1 (Amiga-Texte) werden erkannt. | **Hex-Lesen** zeigt jede Datei als Hex-Dump mit Adressen und ASCII-Spalte. |

![Bildbetrachter](images/klassisch/11-bilder.png)

**Zeigen** öffnet ausgewählte Bilder (PNG, JPEG, GIF, WebP, BMP, ICO). Mit der Maus bzw. zwei Fingern zoomen, mit Wischen, Ziehen mit der Maus oder den Pfeiltasten zum nächsten Bild, Esc schließt. Ist nichts ausgewählt, werden alle Bilder des Verzeichnisses gezeigt.

**Info** zeigt Typ, Größe (bei Verzeichnissen rekursiv berechnet), Datum, Rechte und Pfad:

![Info-Fenster](images/klassisch/09-info.png)

### Laufwerke im klassischen Layout

![Laufwerke und Orte](images/klassisch/10-laufwerke.png)

**Laufwerke** listet je nach System die Laufwerksbuchstaben (Windows), eingehängte Datenträger (`/Volumes`, `/media`, `/mnt`), den internen Speicher und SD-Karten (Android) sowie persönliche Ordner. Ein Klick öffnet den Ort in der Quelle.

Mit **Aktuellen Pfad merken** legen Sie ein Lesezeichen an. Lesezeichen erscheinen unter den Orten. Ein Rechtsklick (langes Drücken) auf ein Lesezeichen entfernt es.

Tipp: Ein Knopf mit dem Befehl **Gehe zu** und einem festen Pfad als Argument (z. B. `~/Downloads`) ist ein Ein-Klick-Lesezeichen.

### Retro-Themes

![Einstellungen](images/klassisch/05-einstellungen-markiert.png)

| Nr. | Einstellung | Beschreibung |
|----:|---|---|
| 1 | **Erscheinungsbild** | Sieben Themes mit Live-Vorschau, siehe unten. |
| 2 | **Röhrenmonitor-Effekt** | Scanlines und Vignette wie auf einem Commodore-1084S. Die Stärke ist einstellbar. |
| 3 | **Skalierung / Knopfhöhe** | Vergrößert die ganze Oberfläche (80–180 %) bzw. die Knöpfe der Bank. |
| 4 | **Sprache** | Deutsch oder Englisch. |
| 5 | **Listen** | Versteckte Dateien, Verzeichnisse zuerst, Spalten Größe/Datum, Doppel- oder Einfachklick. |
| 6 | **Verhalten** | Nachfragen vor Löschen und Überschreiben, Pfade beim Beenden merken. |

Darunter (nicht im Bild) liegen Export, Import und Zurücksetzen der Konfiguration.

#### Die Themes

![Alle Themes im Überblick](images/klassisch/themes-galerie.png)

| Theme | Charakter |
|---|---|
| **Workbench 1.3** | Das ikonische Blau-Orange mit Pixel-Schrift. |
| **Workbench 3.1** | Grau mit blauen Akzenten, wie ab Kickstart 3. |
| **Amiga Klassik** | Dunkle Listen, cyanfarbene Verzeichnisse, grünes Quell- und rotes Ziel-Schild. Standard. |
| **Copper Sunset** | Farbverlauf mit „Copper-Bars“ wie in Amiga-Demos, Glas-Knöpfe. |
| **Neon Synthwave** | Leuchtende Magenta- und Cyan-Ränder mit Glow. |
| **Midnight Glass** | Modernes, ruhiges Dunkel mit Milchglas-Optik. |
| **Paper Light** | Helles, flaches Design für Büro und Tageslicht. |

Mit **Strg + T** oder dem Paletten-Symbol schalten Sie schnell durch alle Themes.

### Klassisch auf Handy und Tablet

![Mobile Ansicht in Workbench 1.3 und Neon](images/klassisch/06-mobil.png)

Auf schmalen Bildschirmen (unter 760 Pixel Breite) zeigt Dateinacht **eine** Liste. Die Schalter **A** und **B** oben wechseln zwischen den beiden Listen – die sichtbare Liste ist immer die Quelle, die andere das Ziel. Der Pfeil-Knopf daneben tauscht beide.

* Tippen auf ein Verzeichnis öffnet es, Tippen auf eine Datei wählt sie aus.
* Langes Drücken wählt auch Verzeichnisse aus.
* Die Buttonbank zeigt höchstens vier Spalten und lässt sich scrollen. Langes Drücken auf einen Knopf löst die Rechtsklick-Funktion aus.

**Android:** Beim ersten Start fragt Dateinacht nach der Berechtigung *Zugriff auf alle Dateien*. Ohne sie sieht die App nur ihren eigenen Speicher.

**iOS/iPadOS:** Apple erlaubt Apps nur den Zugriff auf ihren eigenen Bereich. Dateinacht startet dort im Dokumente-Ordner der App, der in der *Dateien*-App unter „Auf meinem iPhone › Dateinacht“ erscheint. Dateien, die Sie dort hineinlegen, können Sie in Dateinacht verwalten.

### Tastenkürzel im klassischen Layout

| Taste | Funktion |
|---|---|
| **F2** | Umbenennen |
| **F3** | Lesen (Textbetrachter) |
| **F4** | Zeigen (Bildbetrachter) |
| **F5** | Kopieren |
| **F6** | Verschieben |
| **F7** | Neues Verzeichnis |
| **F8 / Entf** | Löschen |
| **F9** | Einstellungen |
| **Rücktaste** | Elternverzeichnis |
| **Tab** | Quelle und Ziel tauschen |
| **Strg + A** | Alles auswählen |
| **Esc** | Auswahl aufheben bzw. laufende Aktion abbrechen |
| **Strg + R** | Neu einlesen |
| **Strg + H** | Versteckte Dateien ein/aus |
| **Strg + T** | Nächstes Theme |
| **Strg + B** | Nächste Buttonbank |
| **Strg + I** | Info |

Auf dem Mac funktioniert zusätzlich **⌘ + A**.

### Befehlsreferenz

Diese Befehle können Sie auf Knöpfe legen. Die ID in Klammern steht in exportierten Konfigurationen und ist auf allen Plattformen – auch auf dem Amiga – gleich.

| Befehl (ID) | Funktion |
|---|---|
| Kopieren (`copy`) | Auswahl von der Quelle ins Ziel kopieren, rekursiv, mit Nachfrage bei Konflikten (Ersetzen / Alle ersetzen / Überspringen / Alle überspringen / Abbrechen). |
| Verschieben (`move`) | Wie Kopieren, danach wird das Original entfernt. Auf demselben Laufwerk wird einfach umbenannt. |
| Kopieren als (`copyas`) | Kopiert jeden Eintrag unter einem neuen Namen. |
| Löschen (`delete`) | Löscht die Auswahl (rekursiv), auf Wunsch mit Sicherheitsabfrage. |
| Umbenennen (`rename`) | Fragt für jeden ausgewählten Eintrag nach dem neuen Namen. |
| Neues Verz. (`makedir`) | Legt ein Verzeichnis in der Quelle an. |
| Neue Datei (`newfile`) | Legt eine leere Datei an. |
| Duplizieren (`duplicate`) | Kopie im selben Verzeichnis („Datei Kopie.txt“). |
| Alle / Keine / Umkehren (`all`, `none`, `toggle`) | Auswahl setzen, aufheben, umkehren. |
| Muster (`pattern`) | Auswahl per Platzhalter; mehrere Muster mit `;`, `,` oder `|` trennen. Argument optional. |
| Filter (`filter`) | Zeigt nur passende Dateien (Verzeichnisse bleiben sichtbar). |
| Elternverz. / Wurzel / Home (`parent`, `root`, `home`) | Navigation in der Quelle. |
| Gehe zu (`goto`) | Öffnet den Pfad aus dem Argument. Ohne Argument wird gefragt. |
| Laufwerke (`drives`) | Laufwerke, Orte und Lesezeichen. |
| Neu lesen (`refresh`) | Beide Listen neu einlesen. |
| Tauschen / Spiegeln (`swap`, `mirror`) | Pfade tauschen bzw. Quelle im Ziel öffnen. |
| Vergleich (`compare`) | Wählt alles aus, was im Ziel fehlt, eine andere Größe hat oder neuer ist – praktisch zum Synchronisieren. |
| Größe (`dirsize`) | Berechnet die Größe ausgewählter (oder aller) Verzeichnisse. |
| Info (`info`) | Eigenschaften der Auswahl. |
| Lesen / Hex-Lesen / Zeigen (`read`, `hexread`, `show`) | Eingebaute Betrachter. |
| Öffnen (`run`) | Öffnet mit dem Standardprogramm des Systems (Desktop). |
| Befehl (`shell`) | Shell-Kommando mit Platzhaltern (Desktop). |
| Versteckte (`hidden`) | Versteckte Dateien ein/aus. |
| Theme (`theme`) | Nächstes Theme oder das Theme mit der ID im Argument (`wb13`, `wb31`, `amiga`, `copper`, `neon`, `glass`, `paper`). |
| Bank (`bank`) | Nächste Bank oder Bank mit Name/Nummer aus dem Argument. |
| Einstellungen / Knöpfe edit. / Über (`settings`, `editbuttons`, `about`) | Öffnet die jeweilige Seite. |
| (nichts) (`nop`) | Platzhalter ohne Funktion. |

---

## Umstieg von VerzeichnisOpus

Dateinacht ist der Nachfolger von VerzeichnisOpus 0.4. Es kann dasselbe, hat aber neuen Namen, neues Design und neue interne Kennungen.

| System | Was passiert |
|---|---|
| **Windows (Setup)** | Das Update aus der App heraus oder der neue Installer entfernt die alte Version und installiert Dateinacht. |
| **Windows portabel** | Die Dateien werden im selben Ordner ersetzt. Neu ist `dateinacht.exe`; die alte EXE bleibt als Kopie, damit Verknüpfungen weiter gehen. |
| **Linux .deb / .rpm** | Das Paket `dateinacht` ersetzt `verzeichnisopus`. |
| **Linux portabel, AppImage** | Das Update tauscht die Dateien aus. Starter und Symbol werden erneuert. War VerzeichnisOpus Standard-Dateimanager, ist es danach Dateinacht. |
| **macOS** | *Dateinacht* in *Programme* ziehen und *VerzeichnisOpus* in den Papierkorb legen. |
| **Android, iPhone, iPad** | Dateinacht erscheint als **neue App neben der alten**. Die alte App bitte von Hand löschen. Einstellungen nehmen Sie über *Einstellungen › Konfiguration exportieren / importieren* mit. |

Auf Windows, Linux und macOS übernimmt Dateinacht beim ersten Start einmalig Einstellungen, Tabs, Server, Knöpfe und Cloud-Konten. Der alte Ordner bleibt unverändert liegen.

---

## Konfiguration sichern und übertragen

Alle Einstellungen, Tabs, gespeicherten Server und Knöpfe liegen in einer einzigen JSON-Datei `dateinacht.json`:

| System | Ort |
|---|---|
| Windows | `%APPDATA%\de.tafkardarso\Dateinacht\` |
| Linux | `~/.local/share/de.tafkardarso.dateinacht/` |
| macOS | `~/Library/Application Support/de.tafkardarso.dateinacht/` |
| Android / iOS | im privaten App-Speicher |

In den Einstellungen unter **Konfiguration** kopiert *Konfiguration in Zwischenablage* alles als JSON. Auf einem anderen Gerät fügen Sie es mit *Konfiguration aus Zwischenablage* wieder ein – so wandert Ihre Buttonbank vom PC aufs Handy. Mit `--config-dir` (siehe [Kommandozeile](#kommandozeile)) lässt sich Dateinacht auch portabel vom USB-Stick betreiben.

Ein Knopf in der JSON-Datei sieht so aus:

```json
{ "label": "Kopieren", "command": "copy", "rightCommand": "copyas", "bg": "#ffff8800", "fg": "#ff000000" }
```


Die Anmeldungen der Cloud-Konten liegen getrennt in `cloud-accounts.json` und werden **nicht** mit exportiert.

## Die Amiga-Version

Für AmigaOS 3.x und AROS gibt es einen eigenen, in C geschriebenen Port mit MUI-Oberfläche. Er folgt demselben Konzept und denselben Befehls-IDs, ist aber bewusst schlank gehalten, damit er auch auf einem A1200 flott läuft.

**Voraussetzungen**

* AmigaOS 3.0 oder neuer mit **MUI 3.8** oder neuer (auch MUI 5), 68000 oder besser.
* AROS x86_64 (Zune ist eingebaut). Für AROS 68k (z. B. ApolloOS) passt die 68k-Version.

**Installation**

1. `Dateinacht-<Version>-AmigaOS-68k.lha` bzw. `…-AROS-x86_64.lha` entpacken: `lha x Dateinacht-0.1.0-AmigaOS-68k.lha RAM:`
2. In der Shell `cd RAM:Dateinacht` und `Installer Install-Dateinacht` starten. Das Skript wählt automatisch die passende Datei für 68000 oder 68020+.
3. Alternativ die Datei `Dateinacht.68k` (68020+) bzw. `Dateinacht.000` (68000) einfach nach `C:` kopieren und in `Dateinacht` umbenennen.

**Bedienung**

* Start: `Dateinacht [linker Pfad] [rechter Pfad]`, ohne Angabe `SYS:` und `RAM:`.
* Klick in eine Liste macht sie zur Quelle. Doppelklick öffnet Verzeichnisse; Dateien zeigt MultiView an.
* Das Elternverzeichnis einer Laufwerkswurzel ist die **Laufwerksliste** mit allen Volumes und Assigns.
* Mittelleiste: `>>` Kopieren, `->` Verschieben, `<>` Tauschen, `=` Spiegeln, `/` Eltern, `:` Wurzel, `DEV` Laufwerke, `R` Neu lesen, `A` Alle, `N` Keine.
* Menü **Knöpfe › Bearbeiten…** öffnet den Button-Editor (Text, Befehl, Argument, Farbe; Neu, Löschen, Hoch, Runter). Mehrzeilige Shell-Befehle trennen Sie mit `\n`.
* Menü **Knöpfe › Vorlage**: *Klassisch*, *Minimal* und *Amiga-Power* (mit WHDLoad, Protect, Type, Avail …).
* **Knöpfe › Speichern** schreibt nach `ENV:` und `ENVARC:Dateinacht.buttons`. Die Datei ist reiner Text und kann auch von Hand bearbeitet werden.
* Menü **Einstellungen**: `.info`-Dateien anzeigen, Nachfrage vor dem Löschen.
* Ctrl-C bricht lange Kopier- oder Löschvorgänge ab.
* Muster folgen der AmigaDOS-Syntax, z. B. `#?.lha` oder `(#?.mod|#?.med)`.

Farben, Schriften und Rahmen stellen Sie auf dem Amiga wie gewohnt in den **MUI-Einstellungen** ein – dadurch passt Dateinacht automatisch zu Ihrer Workbench.

## Kommandozeile

Die Desktop-Versionen verstehen folgende Optionen:

| Option | Wirkung |
|---|---|
| `--left <Pfad>` / `--right <Pfad>` | Startpfade der beiden Listen |
| `--theme <ID>` | Theme beim Start, z. B. `--theme neon` |
| `--lang de\|en` | Sprache |
| `--crt` | Röhren-Effekt einschalten |
| `--config-dir <Pfad>` | Eigener Ordner für die Konfiguration (portabler Betrieb) |
| `--select <Muster>` | Muster in der Quelle vorauswählen |
| `--open <Seite oder Befehl>` | `settings`, `buttons`, `templates`, `network`, `connect`, `cloud`, `search:<Begriff>` oder eine Befehls-ID |
| `<Pfad>` oder `file://…` | Ordner im modernen Layout öffnen (so ruft das System den Dateimanager auf) |
| `--tab <Pfad>` | Weiteren Tab öffnen (mehrfach möglich) |
| `--layout modern\|classic` | Layout beim Start |
| `--appearance system\|light\|dark` | Hell/Dunkel |
| `--accent <#RRGGBB>` | Akzentfarbe |
| `--dual` / `--grid` | Geteilte Ansicht / Kachelansicht |
| `--buttons` / `--toolbar-off` | QuickButtons einblenden / Symbolleiste ausblenden |
| `--search <Begriff>` | Startet mit einer Suche |
| `--set-default` / `--unset-default` | Standard-Dateimanager setzen / zurück zu GNOME Dateien (ohne Fenster, Linux) |
| `recent://` | Startet in *Zuletzt verwendet* |

Beispiele:

```text
dateinacht ~/Bilder --tab smb://nas/fotos --dual
dateinacht --layout classic --left ~/Bilder --right /media/usb --theme wb13
```

Umgebungsvariablen: `VO_SCAN_NETS` (zusätzliche Netze für den Scanner), `VO_DOMAIN` (Domäne vorgeben), `VO_SYSTEM_TITLEBAR=1` (Titelleiste des Systems statt eigener), `VO_WINDOW_SIZE=1360x860` (Fenstergröße), `VO_NO_DEFAULT_PROMPT=1` (keine Frage nach dem Standard-Dateimanager), `VO_NO_UPDATE=1` (keine Update-Suche).

## Fragen und Probleme

**Windows meldet „Der Computer wurde durch Windows geschützt“.**
Das passiert bei neuen Programmen, die noch keine Reputation bei Microsoft SmartScreen haben, oder wenn das Release ohne Code-Signing-Zertifikat gebaut wurde. Klicken Sie auf *Weitere Informationen › Trotzdem ausführen*.

**macOS meldet, die App könne nicht geprüft werden.**
Ist das Release nicht notarisiert, öffnen Sie die App einmal per Rechtsklick › *Öffnen*. Notarisierte Releases starten direkt.

**Linux: Das AppImage startet nicht.**
`chmod +x Dateinacht-*.AppImage`. Auf manchen Systemen fehlt `libfuse2`; dann `--appimage-extract-and-run` anhängen oder das `.deb`/`tar.gz` verwenden.

**Android: Ich sehe keine Dateien.**
Einstellungen › Apps › Dateinacht › Berechtigungen › *Zugriff auf alle Dateien verwalten* erlauben.

**Linux: Im Dock fehlt das App-Symbol.**
GNOME findet das Symbol über die `.desktop`-Datei. Das .deb bringt sie mit. Beim AppImage und beim tar.gz legt Dateinacht sie beim ersten Start selbst unter `~/.local/share/applications/` an, samt Symbolen in `~/.local/share/icons/hicolor/`. Wird das Programm verschoben, aktualisiert es den Eintrag beim nächsten Start. Gegebenenfalls einmal ab- und wieder anmelden.

**Linux: Netzwerkfreigaben lassen sich nicht öffnen.**
Dateinacht nutzt GVfs wie Nautilus. Installieren Sie `gvfs-backends` und `gvfs-fuse` (Debian/Ubuntu) bzw. `gvfs-smb`/`gvfs-fuse` (Fedora/Arch). Für die Freigabeliste hilft zusätzlich `smbclient`. Das `.deb`-Paket empfiehlt diese Pakete automatisch.

**Der Netzwerkscan findet meinen NAS nicht.**
Liegt der NAS in einem anderen Netz (VLAN, VPN), starten Sie mit `VO_SCAN_NETS=192.168.20.0/24`. Sie können ihn aber auch jederzeit über *Mit Server verbinden* direkt eintragen und merken.

**OneDrive/Google meldet „Client-ID fehlt“.**
Siehe [CLOUD.md](CLOUD.md): Dort steht, wie Sie die kostenlose App-Registrierung anlegen.

**Kopieren dauert lange – kann ich abbrechen?**
Ja, mit **Esc** oder dem roten Symbol in der Statuszeile. Bereits kopierte Dateien bleiben erhalten.

**Wie prüfe ich, dass ein Download echt ist?**
Jedes Release enthält `SHA256SUMS` und – wenn ein Signaturschlüssel hinterlegt ist – `.asc`-Signaturen. Siehe [Signierung](SIGNIERUNG.md).

---

*Dateinacht ist freie Software unter der MIT-Lizenz. Quelltext, Fehlermeldungen und Ideen: <https://github.com/dhartmann1979/VerzeichnisOpus>*
