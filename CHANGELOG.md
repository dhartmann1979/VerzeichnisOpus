# Änderungen

## 0.5.0 – 2026-12-25

**VerzeichnisOpus heißt jetzt Dateinacht**

* Neuer Name in App, Paketen, Installern, Handbuch und Website
* Neues Logo, Banner und App-Icons für alle Systeme
* Neues Standard-Design **Tafkardarso**: nachtblau, kantig, Neonkanten, Schriften Exo 2 und IBM Plex Sans; *wie System*, *Hell* und *Dunkel* bleiben wählbar
* Eigener Symbolsatz mit 85 Symbolen
* Windows, Linux, macOS: Einstellungen, Tabs, Server, Knöpfe und Cloud-Konten werden beim ersten Start übernommen; die Rolle als Standard-Dateimanager unter Linux ebenso
* Android und iOS: neue App-Kennung, Dateinacht erscheint neben der alten App; diese bitte von Hand löschen
* Update aus 0.4 heraus: Das Release enthält übergangsweise auch Dateien mit den alten Namen


## 0.4.0 – 2026-12-23

**Automatische Updates aus GitHub**

* VerzeichnisOpus prüft beim Start und zu jeder vollen Stunde, ob es ein neues Release gibt
* Die passende Datei wird im Hintergrund geladen und gegen `SHA256SUMS` geprüft, erst dann wird gefragt
* Ein Klick installiert und startet neu: AppImage und portable Linux-Installation tauschen sich selbst aus, .deb/.rpm über `pkexec`, Windows-Installer still mit UAC-Abfrage, Windows portabel, macOS öffnet das DMG, Android über den System-Installer
* *Einstellungen › Aktualisierungen*: automatisch ein/aus, Jetzt prüfen, Stand und Fortschritt
* Android: fehlende Internet-Berechtigung im Release-Build ergänzt (betraf auch die Cloud-Anbindung)

## 0.3.0 – 2026-12-23

**GNOME Dateien ersetzen**

* Beim ersten Start unter Linux fragt VerzeichnisOpus einmal, ob es GNOME Dateien als Standard-Dateimanager ersetzen soll; *Einstellungen › System-Integration* hat dafür *Übernehmen* und neu *Zurücksetzen*
* *„Im Ordner anzeigen“* aus Firefox, Chrome, Thunderbird und Co. startet VerzeichnisOpus jetzt auch, wenn es nicht läuft (D-Bus-Dienst `org.freedesktop.FileManager1` im Benutzerordner), und öffnet genau den Ordner
* Neu in der Kommandozeile: `verzeichnisopus --set-default` und `--unset-default`
* **Zuletzt verwendet** in der Seitenleiste – dieselbe Liste wie in GNOME Dateien (`recently-used.xbel`)
* **Vorschaubilder** für PDF, Videos, Office, Schriften und RAW in der Kachelansicht – aus dem GNOME-Vorschau-Speicher oder mit denselben Thumbnailern erzeugt
* **Neues Dokument** aus dem Ordner *Vorlagen* im Kontextmenü

**Installierbar auf jedem Linux**

* Neuer Installer: `curl -fsSL …/releases/latest/download/install.sh | sh` wählt .deb, .rpm oder das portable Archiv, prüft die Prüfsumme, legt Starter und Symbole an; mit `--default`, `--portable`, `--system`, `--uninstall`
* Neu: **.rpm** für Fedora und openSUSE
* Neu: **PKGBUILD** für Arch, Manjaro und EndeavourOS

## 0.2.1 – 2026-12-18

**GNOME-Online-Konten und alles aus GVfs**

* Google Drive, Microsoft 365/OneDrive, Nextcloud, ownCloud und WebDAV aus *GNOME-Einstellungen › Online-Konten* erscheinen automatisch unter *Cloud* – eingehängt oder nicht, Einhängen per Klick, ohne Client-ID
* Google Drive über GIO mit echten Datei- und Ordnernamen statt IDs, inklusive Kopieren, Hoch-/Herunterladen, Neuer Ordner, Umbenennen, Löschen
* Android-Handys (MTP), iPhone/iPad (AFC) und Kameras (PTP) unter *Laufwerke* mit Einhängen und Auswerfen
* Alle GVfs-Mounts (auch von Nautilus) unter *Netzwerk*; alle GVfs-Adressen in der Pfadleiste (`google-drive://`, `mtp://`, `afc://`, `gphoto2://`, `admin://` …)
* Ohne gvfsd-fuse arbeitet VerzeichnisOpus automatisch direkt über GIO
* „Cloud-Konto hinzufügen“ öffnet auf Wunsch die GNOME-Online-Konten

**App-Symbol**

* AppImage und tar.gz legen beim Start `.desktop`-Datei und Symbole unter `~/.local/share` an, damit GNOME im Dock und in der Übersicht das richtige Symbol zeigt

## 0.2.0 – 2026-12-17

Der große Umbau zum modernen Datei-Explorer. Das klassische Opus-Layout bleibt per Schalter erhalten.

**Modernes Explorer-Layout**

* GNOME/libadwaita-Optik mit eigener Titelleiste, Inter-Schrift, Systemakzentfarbe und Hell/Dunkel nach System (GNOME, Windows, macOS)
* Tabs (umsortierbar, werden gespeichert), geteilte Ansicht mit eigenen Tabs je Bereich
* Kopfleiste mit Zurück/Vor/Hoch, anklickbarer Pfadleiste und Pfadeingabe (Strg + L)
* Symbolleiste, Seitenleiste (Orte, Laufwerke, Netzwerk, Cloud, Lesezeichen), Statuszeile mit Zwischenablage und freiem Speicher
* Liste mit Spalten oder Kacheln mit Vorschaubildern, Zoom per Strg + +/-
* Kontextmenüs, Kopieren/Ausschneiden/Einfügen, Mehrfach-Umbenennen mit Muster, Papierkorb des Systems, ZIP packen, ZIP/TAR entpacken, Eigenschaften, Terminal hier öffnen
* Rekursive Suche mit Live-Treffern und Fundort
* Über 30 Tastenkürzel, Übersicht im Hauptmenü
* QuickButtons auch im modernen Layout
* Mobil-Layout mit Schublade, Tabs und unterer Leiste

**Laufwerke und Netzwerk**

* Automatische Erkennung von Platten, USB-Sticks und SD-Karten mit Füllstand, Einhängen und sicherem Auswerfen
* Netzwerk-Scanner: Portscan, NetBIOS, mDNS und DNS-SRV; erkennt NAS, Windows-Arbeitsgruppen, Domänen samt Domänencontrollern, Linux-Server und Drucker
* SMB, SFTP, FTP, WebDAV und NFS; Anmeldung mit Benutzer, Domäne und Passwort; gemerkte Server
* Linux über GVfs (wie Nautilus), Windows über UNC/`net use`, macOS über `mount volume`

**Cloud**

* OneDrive (privat und Microsoft 365) und Google Drive direkt angebunden: durchsuchen, öffnen, hoch- und herunterladen, anlegen, umbenennen, löschen
* Lokale Sync-Ordner und GNOME-Online-Konten werden erkannt
* Client-IDs per Einstellungen oder beim Bauen (`--dart-define`)

**Systemintegration**

* Als Standard-Dateimanager einstellbar (Linux `xdg-mime`, Windows Registry)
* Linux: D-Bus `org.freedesktop.FileManager1`, App-ID `de.verzeichnisopus.VerzeichnisOpus`, AppStream-Metadaten, Desktop-Aktionen
* Windows-Installer: Explorer-Kontextmenü „Mit VerzeichnisOpus öffnen“ und optional Standard für Ordner

**Branding und Doku**

* Neues Logo-Set, Banner, Social-Preview, Favicons und App-Icons für alle Systeme
* Handbuch neu mit markierten Screenshots, neue Seiten zu Netzwerk und Cloud, Doku-Website auf GitHub Pages

## 0.1.0 – 2026-12-17

Erste Version.

**Desktop und Mobil (Windows, Linux, macOS, Android, iOS)**

* Zwei Dateilisten mit Quelle/Ziel-Prinzip, Mittelleiste, Statuszeile und Fortschrittsanzeige
* Kopieren, Verschieben, Kopieren als, Löschen, Umbenennen, Duplizieren, Neues Verzeichnis, Neue Datei – rekursiv, mit Konfliktabfrage und Abbruch
* Auswahl per Klick, Bereich, Muster, Umkehren und Vergleich mit dem Ziel
* Ziehen und Ablegen zwischen den Listen (Umschalt = verschieben)
* Frei konfigurierbare Buttonbänke mit Links- und Rechtsklick-Funktion, eigenen Farben und Tooltips
* Button-Editor und vier Vorlagen: Klassisch, Modern minimal, Power-User, Mobil kompakt
* Shell-Befehle mit Platzhaltern `{f} {F} {n} {N} {s} {d}`
* Eingebaute Betrachter für Text, Hex und Bilder
* Laufwerke, Orte und Lesezeichen
* Sieben Themes (Workbench 1.3, Workbench 3.1, Opus 4 Klassik, Copper Sunset, Neon Synthwave, Midnight Glass, Paper Light) und Röhrenmonitor-Effekt
* Deutsch und Englisch, Skalierung, Tastenkürzel, Konfiguration als JSON exportieren und importieren
* Handy-Layout mit A/B-Umschaltung

**Amiga (AmigaOS 3.x 68000/68020+ und AROS x86_64)**

* Nativer MUI/Zune-Port in C mit zwei Listen, Laufwerksliste, Mittelleiste und Buttonbänken
* Button-Editor, drei Vorlagen, Speichern in ENV:/ENVARC:
* LhA-Archive mit Installer-Skript

**Pakete**

* Windows: signierbarer NSIS-Installer und portables ZIP, Visual-C++-Runtime enthalten
* Linux: AppImage, .deb und tar.gz
* macOS: DMG und ZIP, Signatur und Notarisierung unter Linux mit rcodesign
* Android: APKs (universal und je Architektur) und AAB
* iOS: IPA
* Prüfsummen und GPG-Signaturen
