/// Alle internen Befehle, die auf QuickButtons gelegt werden können.
library;

class CommandInfo {
  const CommandInfo(
    this.id,
    this.de,
    this.en,
    this.descDe,
    this.descEn, {
    this.argHintDe = '',
    this.argHintEn = '',
    this.desktopOnly = false,
  });
  final String id;
  final String de;
  final String en;
  final String descDe;
  final String descEn;
  final String argHintDe;
  final String argHintEn;
  final bool desktopOnly;

  bool get takesArg => argHintDe.isNotEmpty;
  String name(String lang) => lang == 'de' ? de : en;
  String desc(String lang) => lang == 'de' ? descDe : descEn;
  String argHint(String lang) => lang == 'de' ? argHintDe : argHintEn;
}

class Commands {
  static const List<CommandInfo> all = [
    CommandInfo(
      'copy',
      'Kopieren',
      'Copy',
      'Kopiert die Auswahl von der Quelle ins Ziel.',
      'Copies the selection from source to destination.',
    ),
    CommandInfo(
      'move',
      'Verschieben',
      'Move',
      'Verschiebt die Auswahl ins Ziel.',
      'Moves the selection to the destination.',
    ),
    CommandInfo(
      'copyas',
      'Kopieren als',
      'Copy as',
      'Kopiert jede Datei unter neuem Namen ins Ziel.',
      'Copies every file to the destination under a new name.',
    ),
    CommandInfo(
      'delete',
      'Löschen',
      'Delete',
      'Löscht die Auswahl (mit Nachfrage).',
      'Deletes the selection (asks first).',
    ),
    CommandInfo(
      'rename',
      'Umbenennen',
      'Rename',
      'Benennt die ausgewählten Einträge um.',
      'Renames the selected entries.',
    ),
    CommandInfo(
      'makedir',
      'Neues Verz.',
      'MakeDir',
      'Legt in der Quelle ein neues Verzeichnis an.',
      'Creates a new directory in the source.',
    ),
    CommandInfo(
      'newfile',
      'Neue Datei',
      'New file',
      'Legt eine leere Textdatei an.',
      'Creates an empty text file.',
    ),
    CommandInfo(
      'duplicate',
      'Duplizieren',
      'Duplicate',
      'Kopiert die Auswahl im selben Verzeichnis.',
      'Copies the selection within the same directory.',
    ),
    CommandInfo(
      'all',
      'Alle',
      'All',
      'Wählt alle Einträge der Quelle aus.',
      'Selects everything in the source.',
    ),
    CommandInfo(
      'none',
      'Keine',
      'None',
      'Hebt die Auswahl auf.',
      'Clears the selection.',
    ),
    CommandInfo(
      'toggle',
      'Umkehren',
      'Toggle',
      'Kehrt die Auswahl um.',
      'Inverts the selection.',
    ),
    CommandInfo(
      'pattern',
      'Muster',
      'Pattern',
      'Wählt Einträge per Muster (z. B. *.jpg).',
      'Selects entries matching a pattern (e.g. *.jpg).',
      argHintDe: 'Muster, z. B. *.txt (leer = nachfragen)',
      argHintEn: 'pattern, e.g. *.txt (empty = ask)',
    ),
    CommandInfo(
      'parent',
      'Elternverz.',
      'Parent',
      'Wechselt eine Ebene höher.',
      'Goes one level up.',
    ),
    CommandInfo(
      'root',
      'Wurzel',
      'Root',
      'Springt zur Wurzel des Laufwerks.',
      'Jumps to the root of the drive.',
    ),
    CommandInfo(
      'home',
      'Home',
      'Home',
      'Springt ins Benutzerverzeichnis.',
      'Jumps to the home directory.',
    ),
    CommandInfo(
      'goto',
      'Gehe zu',
      'Go to',
      'Öffnet einen festen Pfad in der Quelle.',
      'Opens a fixed path in the source.',
      argHintDe: 'Pfad, z. B. ~/Downloads',
      argHintEn: 'path, e.g. ~/Downloads',
    ),
    CommandInfo(
      'drives',
      'Laufwerke',
      'Drives',
      'Zeigt Laufwerke und wichtige Orte.',
      'Shows drives and places.',
    ),
    CommandInfo(
      'refresh',
      'Neu lesen',
      'Rescan',
      'Liest beide Listen neu ein.',
      'Rereads both listers.',
    ),
    CommandInfo(
      'swap',
      'Tauschen',
      'Swap',
      'Tauscht die Pfade beider Listen.',
      'Swaps the paths of both listers.',
    ),
    CommandInfo(
      'mirror',
      'Spiegeln',
      'Mirror',
      'Öffnet den Quellpfad auch im Ziel.',
      'Opens the source path in the destination.',
    ),
    CommandInfo(
      'compare',
      'Vergleich',
      'Compare',
      'Markiert Einträge, die im Ziel fehlen oder neuer sind.',
      'Selects entries that are missing or newer than in the destination.',
    ),
    CommandInfo(
      'dirsize',
      'Größe',
      'GetSizes',
      'Berechnet die Größe ausgewählter Verzeichnisse.',
      'Calculates the size of selected directories.',
    ),
    CommandInfo(
      'info',
      'Info',
      'Info',
      'Zeigt Eigenschaften der Auswahl.',
      'Shows properties of the selection.',
    ),
    CommandInfo(
      'read',
      'Lesen',
      'Read',
      'Zeigt Textdateien im eingebauten Betrachter.',
      'Shows text files in the built-in viewer.',
    ),
    CommandInfo(
      'hexread',
      'Hex-Lesen',
      'HexRead',
      'Zeigt Dateien als Hex-Dump.',
      'Shows files as hex dump.',
    ),
    CommandInfo(
      'show',
      'Zeigen',
      'Show',
      'Zeigt Bilder im eingebauten Bildbetrachter.',
      'Shows images in the built-in viewer.',
    ),
    CommandInfo(
      'run',
      'Öffnen',
      'Run',
      'Öffnet die Auswahl mit dem Standardprogramm des Systems.',
      'Opens the selection with the system default program.',
      desktopOnly: true,
    ),
    CommandInfo(
      'shell',
      'Befehl',
      'Command',
      'Führt ein Shell-Kommando aus. Platzhalter: {f} erste Datei, {F} alle Dateien, {s} Quelle, {d} Ziel, {n} Dateiname, {N} alle Namen.',
      'Runs a shell command. Placeholders: {f} first file, {F} all files, {s} source, {d} destination, {n} file name, {N} all names.',
      argHintDe: 'z. B. zip -r {d}/archiv.zip {F}',
      argHintEn: 'e.g. zip -r {d}/archive.zip {F}',
      desktopOnly: true,
    ),
    CommandInfo(
      'filter',
      'Filter',
      'Filter',
      'Zeigt nur Einträge, die zum Muster passen.',
      'Shows only entries matching a pattern.',
      argHintDe: 'Muster (leer = nachfragen)',
      argHintEn: 'pattern (empty = ask)',
    ),
    CommandInfo(
      'hidden',
      'Versteckte',
      'Hidden',
      'Schaltet versteckte Dateien ein/aus.',
      'Toggles hidden files.',
    ),
    CommandInfo(
      'theme',
      'Theme',
      'Theme',
      'Wechselt zum nächsten oder zu einem bestimmten Theme.',
      'Switches to the next or a specific theme.',
      argHintDe: 'Theme-ID (leer = nächstes)',
      argHintEn: 'theme id (empty = next)',
    ),
    CommandInfo(
      'bank',
      'Bank',
      'Bank',
      'Wechselt die Buttonbank.',
      'Switches the button bank.',
      argHintDe: 'Name oder Nummer (leer = nächste)',
      argHintEn: 'name or number (empty = next)',
    ),
    CommandInfo(
      'settings',
      'Einstellungen',
      'Settings',
      'Öffnet die Einstellungen.',
      'Opens the settings.',
    ),
    CommandInfo(
      'editbuttons',
      'Knöpfe edit.',
      'Edit buttons',
      'Öffnet den Button-Editor.',
      'Opens the button editor.',
    ),
    CommandInfo(
      'about',
      'Über',
      'About',
      'Zeigt Informationen über VerzeichnisOpus.',
      'Shows information about VerzeichnisOpus.',
    ),
    CommandInfo(
      'nop',
      '(nichts)',
      '(nothing)',
      'Ohne Funktion, z. B. als Platzhalter.',
      'No function, e.g. as spacer.',
    ),
  ];

  static final Map<String, CommandInfo> byId = {for (final c in all) c.id: c};
}
