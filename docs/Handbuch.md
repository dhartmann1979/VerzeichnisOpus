---
title: "VerzeichnisOpus – Handbuch"
subtitle: "Version 0.1.0"
lang: de
---

# VerzeichnisOpus – Handbuch

![VerzeichnisOpus](images/icon.png){width=96px}

VerzeichnisOpus bringt das Bedienkonzept des legendären **Directory Opus** vom Amiga in die heutige Zeit: zwei Dateilisten nebeneinander, eine ist immer die **Quelle**, die andere das **Ziel**, und darunter eine Bank aus frei belegbaren **QuickButtons**, die genau das tun, was Sie ihnen sagen.

Das Programm läuft auf **Windows, Linux, macOS, Android und iOS** (eine gemeinsame Flutter-Codebasis) sowie als eigenständiger, nativer MUI-Port auf **AmigaOS 3.x (68k)** und **AROS**.

> VerzeichnisOpus ist ein unabhängiges Open-Source-Projekt und steht in keiner Verbindung zu GPSoftware, den Rechteinhabern von Directory Opus.

## Inhalt

1. [Das Hauptfenster](#das-hauptfenster)
2. [Quelle und Ziel](#quelle-und-ziel)
3. [Dateien auswählen](#dateien-auswählen)
4. [Die Buttonbank](#die-buttonbank)
5. [Knöpfe selbst gestalten](#knöpfe-selbst-gestalten)
6. [Vorlagen](#vorlagen)
7. [Eigene Befehle mit Platzhaltern](#eigene-befehle-mit-platzhaltern)
8. [Betrachter für Text, Hex und Bilder](#betrachter-für-text-hex-und-bilder)
9. [Laufwerke, Orte und Lesezeichen](#laufwerke-orte-und-lesezeichen)
10. [Einstellungen und Themes](#einstellungen-und-themes)
11. [Handy und Tablet](#handy-und-tablet)
12. [Tastenkürzel](#tastenkürzel)
13. [Befehlsreferenz](#befehlsreferenz)
14. [Konfiguration sichern und übertragen](#konfiguration-sichern-und-übertragen)
15. [Die Amiga-Version](#die-amiga-version)
16. [Kommandozeile](#kommandozeile)
17. [Fragen und Probleme](#fragen-und-probleme)

---

## Das Hauptfenster

![Das Hauptfenster mit nummerierten Bereichen](images/01-hauptfenster-markiert.png)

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

## Quelle und Ziel

Wie beim Original gibt es immer genau eine **Quelle** und ein **Ziel**:

* Klicken Sie irgendwo in eine Liste, wird sie zur Quelle. Die andere wird automatisch zum Ziel.
* Die Taste **Tab** wechselt Quelle und Ziel.
* Befehle wie *Kopieren*, *Verschieben* oder *Löschen* arbeiten immer mit der **Auswahl in der Quelle** und schreiben ins **Ziel**.
* *Tauschen* vertauscht die Pfade der beiden Listen, *Spiegeln* öffnet den Quellpfad auch im Ziel.

**Ziehen und Ablegen** (Desktop): Ziehen Sie Dateien mit der Maus in die andere Liste, werden sie dorthin kopiert. Halten Sie dabei **Umschalt** gedrückt, werden sie verschoben.

## Dateien auswählen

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

## Die Buttonbank

Die Buttonbank ist das Herzstück. Jeder Knopf hat

* eine **Beschriftung** und optional einen **Tooltip**,
* eine **Linksklick-Funktion** (Tippen auf dem Handy),
* eine optionale **Rechtsklick-Funktion** (langes Drücken auf dem Handy),
* eigene **Farben** für Hintergrund und Schrift – oder die Farben des Themes.

Die Standardbank „Opus“ legt zum Beispiel auf *Kopieren* links *Kopieren* und rechts *Kopieren als*, auf *Info* rechts *Größe* und auf *Lesen* rechts *Hex-Lesen*. Fahren Sie mit der Maus über einen Knopf, zeigt der Tooltip beide Funktionen.

Sie können beliebig viele Bänke anlegen und über die Reiter (11) oder den Befehl *Bank* (Strg + B) wechseln.

## Knöpfe selbst gestalten

Den Editor öffnen Sie über das Raster-Symbol in der Werkzeugleiste, den Befehl *Knöpfe edit.* oder per Rechtsklick auf *Einstellungen* in der Standardbank.

![Der Button-Editor](images/03-editor-markiert.png)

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

## Vorlagen

![Vorlagen für Buttonbänke](images/04-vorlagen.png)

| Vorlage | Inhalt |
|---|---|
| **Klassisch (Opus 4 Stil)** | Die bekannte bunte Bank mit 2 × 8 Knöpfen plus eine Bank „Extras“. |
| **Modern minimal** | Eine schlanke Reihe mit den wichtigsten Befehlen – ideal für Laptops. |
| **Power-User** | Klassisch plus eine Bank „Shell“ mit ZIP/LhA packen und entpacken, Git-Status, Git-Pull, Terminal und MD5. |
| **Mobil kompakt** | Große Knöpfe in vier Spalten für die Touch-Bedienung. |

Nach der Auswahl fragt VerzeichnisOpus, ob die Vorlage Ihre Bänke **ersetzen** oder **angehängt** werden soll. Angehängte Vorlagen lassen sich danach wie jede andere Bank bearbeiten.

## Eigene Befehle mit Platzhaltern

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

## Betrachter für Text, Hex und Bilder

| | |
|---|---|
| ![Textbetrachter](images/07-text.png) | ![Hex-Betrachter](images/08-hex.png) |
| **Lesen** zeigt Textdateien mit Zeilennummern. Text lässt sich markieren und kopieren. UTF-8 und Latin-1 (Amiga-Texte) werden erkannt. | **Hex-Lesen** zeigt jede Datei als Hex-Dump mit Adressen und ASCII-Spalte. |

![Bildbetrachter](images/11-bilder.png)

**Zeigen** öffnet ausgewählte Bilder (PNG, JPEG, GIF, WebP, BMP, ICO). Mit der Maus bzw. zwei Fingern zoomen, mit Wischen, Ziehen mit der Maus oder den Pfeiltasten zum nächsten Bild, Esc schließt. Ist nichts ausgewählt, werden alle Bilder des Verzeichnisses gezeigt.

**Info** zeigt Typ, Größe (bei Verzeichnissen rekursiv berechnet), Datum, Rechte und Pfad:

![Info-Fenster](images/09-info.png)

## Laufwerke, Orte und Lesezeichen

![Laufwerke und Orte](images/10-laufwerke.png)

**Laufwerke** listet je nach System die Laufwerksbuchstaben (Windows), eingehängte Datenträger (`/Volumes`, `/media`, `/mnt`), den internen Speicher und SD-Karten (Android) sowie persönliche Ordner. Ein Klick öffnet den Ort in der Quelle.

Mit **Aktuellen Pfad merken** legen Sie ein Lesezeichen an. Lesezeichen erscheinen unter den Orten. Ein Rechtsklick (langes Drücken) auf ein Lesezeichen entfernt es.

Tipp: Ein Knopf mit dem Befehl **Gehe zu** und einem festen Pfad als Argument (z. B. `~/Downloads`) ist ein Ein-Klick-Lesezeichen.

## Einstellungen und Themes

![Einstellungen](images/05-einstellungen-markiert.png)

| Nr. | Einstellung | Beschreibung |
|----:|---|---|
| 1 | **Erscheinungsbild** | Sieben Themes mit Live-Vorschau, siehe unten. |
| 2 | **Röhrenmonitor-Effekt** | Scanlines und Vignette wie auf einem Commodore-1084S. Die Stärke ist einstellbar. |
| 3 | **Skalierung / Knopfhöhe** | Vergrößert die ganze Oberfläche (80–180 %) bzw. die Knöpfe der Bank. |
| 4 | **Sprache** | Deutsch oder Englisch. |
| 5 | **Listen** | Versteckte Dateien, Verzeichnisse zuerst, Spalten Größe/Datum, Doppel- oder Einfachklick. |
| 6 | **Verhalten** | Nachfragen vor Löschen und Überschreiben, Pfade beim Beenden merken. |

Darunter (nicht im Bild) liegen Export, Import und Zurücksetzen der Konfiguration.

### Die Themes

![Alle Themes im Überblick](images/themes-galerie.png)

| Theme | Charakter |
|---|---|
| **Workbench 1.3** | Das ikonische Blau-Orange mit Pixel-Schrift. |
| **Workbench 3.1** | Grau mit blauen Akzenten, wie ab Kickstart 3. |
| **Opus 4 Klassik** | Dunkle Listen, cyanfarbene Verzeichnisse, grünes Quell- und rotes Ziel-Schild. Standard. |
| **Copper Sunset** | Farbverlauf mit „Copper-Bars“ wie in Amiga-Demos, Glas-Knöpfe. |
| **Neon Synthwave** | Leuchtende Magenta- und Cyan-Ränder mit Glow. |
| **Midnight Glass** | Modernes, ruhiges Dunkel mit Milchglas-Optik. |
| **Paper Light** | Helles, flaches Design für Büro und Tageslicht. |

Mit **Strg + T** oder dem Paletten-Symbol schalten Sie schnell durch alle Themes.

## Handy und Tablet

![Mobile Ansicht in Workbench 1.3 und Neon](images/06-mobil.png)

Auf schmalen Bildschirmen (unter 760 Pixel Breite) zeigt VerzeichnisOpus **eine** Liste. Die Schalter **A** und **B** oben wechseln zwischen den beiden Listen – die sichtbare Liste ist immer die Quelle, die andere das Ziel. Der Pfeil-Knopf daneben tauscht beide.

* Tippen auf ein Verzeichnis öffnet es, Tippen auf eine Datei wählt sie aus.
* Langes Drücken wählt auch Verzeichnisse aus.
* Die Buttonbank zeigt höchstens vier Spalten und lässt sich scrollen. Langes Drücken auf einen Knopf löst die Rechtsklick-Funktion aus.

**Android:** Beim ersten Start fragt VerzeichnisOpus nach der Berechtigung *Zugriff auf alle Dateien*. Ohne sie sieht die App nur ihren eigenen Speicher.

**iOS/iPadOS:** Apple erlaubt Apps nur den Zugriff auf ihren eigenen Bereich. VerzeichnisOpus startet dort im Dokumente-Ordner der App, der in der *Dateien*-App unter „Auf meinem iPhone › VerzeichnisOpus“ erscheint. Dateien, die Sie dort hineinlegen, können Sie in VerzeichnisOpus verwalten.

## Tastenkürzel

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

## Befehlsreferenz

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
| Theme (`theme`) | Nächstes Theme oder das Theme mit der ID im Argument (`wb13`, `wb31`, `opus4`, `copper`, `neon`, `glass`, `paper`). |
| Bank (`bank`) | Nächste Bank oder Bank mit Name/Nummer aus dem Argument. |
| Einstellungen / Knöpfe edit. / Über (`settings`, `editbuttons`, `about`) | Öffnet die jeweilige Seite. |
| (nichts) (`nop`) | Platzhalter ohne Funktion. |

## Konfiguration sichern und übertragen

Alle Einstellungen und Knöpfe liegen in einer einzigen JSON-Datei `verzeichnisopus.json`:

| System | Ort |
|---|---|
| Windows | `%APPDATA%\de.verzeichnisopus\VerzeichnisOpus\` |
| Linux | `~/.local/share/de.verzeichnisopus.verzeichnis_opus/` |
| macOS | `~/Library/Application Support/de.verzeichnisopus.verzeichnisOpus/` |
| Android / iOS | im privaten App-Speicher |

In den Einstellungen unter **Konfiguration** kopiert *Konfiguration in Zwischenablage* alles als JSON. Auf einem anderen Gerät fügen Sie es mit *Konfiguration aus Zwischenablage* wieder ein – so wandert Ihre Buttonbank vom PC aufs Handy. Mit `--config-dir` (siehe [Kommandozeile](#kommandozeile)) lässt sich VerzeichnisOpus auch portabel vom USB-Stick betreiben.

Ein Knopf in der JSON-Datei sieht so aus:

```json
{ "label": "Kopieren", "command": "copy", "rightCommand": "copyas", "bg": "#ffff8800", "fg": "#ff000000" }
```

## Die Amiga-Version

Für AmigaOS 3.x und AROS gibt es einen eigenen, in C geschriebenen Port mit MUI-Oberfläche. Er folgt demselben Konzept und denselben Befehls-IDs, ist aber bewusst schlank gehalten, damit er auch auf einem A1200 flott läuft.

**Voraussetzungen**

* AmigaOS 3.0 oder neuer mit **MUI 3.8** oder neuer (auch MUI 5), 68000 oder besser.
* AROS x86_64 (Zune ist eingebaut). Für AROS 68k (z. B. ApolloOS) passt die 68k-Version.

**Installation**

1. `VerzeichnisOpus-<Version>-AmigaOS-68k.lha` bzw. `…-AROS-x86_64.lha` entpacken: `lha x VerzeichnisOpus-0.1.0-AmigaOS-68k.lha RAM:`
2. In der Shell `cd RAM:VerzeichnisOpus` und `Installer Install-VerzeichnisOpus` starten. Das Skript wählt automatisch die passende Datei für 68000 oder 68020+.
3. Alternativ die Datei `VerzeichnisOpus.68k` (68020+) bzw. `VerzeichnisOpus.000` (68000) einfach nach `C:` kopieren und in `VerzeichnisOpus` umbenennen.

**Bedienung**

* Start: `VerzeichnisOpus [linker Pfad] [rechter Pfad]`, ohne Angabe `SYS:` und `RAM:`.
* Klick in eine Liste macht sie zur Quelle. Doppelklick öffnet Verzeichnisse; Dateien zeigt MultiView an.
* Das Elternverzeichnis einer Laufwerkswurzel ist die **Laufwerksliste** mit allen Volumes und Assigns.
* Mittelleiste: `>>` Kopieren, `->` Verschieben, `<>` Tauschen, `=` Spiegeln, `/` Eltern, `:` Wurzel, `DEV` Laufwerke, `R` Neu lesen, `A` Alle, `N` Keine.
* Menü **Knöpfe › Bearbeiten…** öffnet den Button-Editor (Text, Befehl, Argument, Farbe; Neu, Löschen, Hoch, Runter). Mehrzeilige Shell-Befehle trennen Sie mit `\n`.
* Menü **Knöpfe › Vorlage**: *Klassisch*, *Minimal* und *Amiga-Power* (mit WHDLoad, Protect, Type, Avail …).
* **Knöpfe › Speichern** schreibt nach `ENV:` und `ENVARC:VerzeichnisOpus.buttons`. Die Datei ist reiner Text und kann auch von Hand bearbeitet werden.
* Menü **Einstellungen**: `.info`-Dateien anzeigen, Nachfrage vor dem Löschen.
* Ctrl-C bricht lange Kopier- oder Löschvorgänge ab.
* Muster folgen der AmigaDOS-Syntax, z. B. `#?.lha` oder `(#?.mod|#?.med)`.

Farben, Schriften und Rahmen stellen Sie auf dem Amiga wie gewohnt in den **MUI-Einstellungen** ein – dadurch passt VerzeichnisOpus automatisch zu Ihrer Workbench.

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
| `--open <Seite oder Befehl>` | `settings`, `buttons`, `templates` oder eine Befehls-ID wie `drives` |

Beispiel: `verzeichnis_opus --left ~/Bilder --right /media/usb --theme wb13`

## Fragen und Probleme

**Windows meldet „Der Computer wurde durch Windows geschützt“.**
Das passiert bei neuen Programmen, die noch keine Reputation bei Microsoft SmartScreen haben, oder wenn das Release ohne Code-Signing-Zertifikat gebaut wurde. Klicken Sie auf *Weitere Informationen › Trotzdem ausführen*.

**macOS meldet, die App könne nicht geprüft werden.**
Ist das Release nicht notarisiert, öffnen Sie die App einmal per Rechtsklick › *Öffnen*. Notarisierte Releases starten direkt.

**Linux: Das AppImage startet nicht.**
`chmod +x VerzeichnisOpus-*.AppImage`. Auf manchen Systemen fehlt `libfuse2`; dann `--appimage-extract-and-run` anhängen oder das `.deb`/`tar.gz` verwenden.

**Android: Ich sehe keine Dateien.**
Einstellungen › Apps › VerzeichnisOpus › Berechtigungen › *Zugriff auf alle Dateien verwalten* erlauben.

**Kopieren dauert lange – kann ich abbrechen?**
Ja, mit **Esc** oder dem roten Symbol in der Statuszeile. Bereits kopierte Dateien bleiben erhalten.

**Wie prüfe ich, dass ein Download echt ist?**
Jedes Release enthält `SHA256SUMS` und – wenn ein Signaturschlüssel hinterlegt ist – `.asc`-Signaturen. Siehe [Signierung](SIGNIERUNG.md).

---

*VerzeichnisOpus ist freie Software unter der MIT-Lizenz. Quelltext, Fehlermeldungen und Ideen: <https://github.com/dhartmann1979/VerzeichnisOpus>*
