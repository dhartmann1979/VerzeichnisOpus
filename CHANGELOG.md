# Änderungen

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
