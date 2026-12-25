/// Vorlagen für Buttonbänke. Der Nutzer kann sie im Button-Editor laden
/// und danach frei anpassen.
library;

import '../i18n.dart' as i18n;
import 'buttons.dart';

String _loc(String s) {
  final parts = s.split('|');
  return i18n.lang == 'de' || parts.length < 2 ? parts.first : parts[1];
}

class BankTemplate {
  const BankTemplate(
    this.id,
    this.nameDe,
    this.nameEn,
    this.descDe,
    this.descEn,
    this.build,
  );
  final String id;
  final String nameDe;
  final String nameEn;
  final String descDe;
  final String descEn;
  final List<ButtonBank> Function() build;
  String name(String lang) => lang == 'de' ? nameDe : nameEn;
  String desc(String lang) => lang == 'de' ? descDe : descEn;
}

ButtonDef _b(
  String label,
  String cmd, {
  String arg = '',
  String r = '',
  String rArg = '',
  int? bg,
  int? fg,
  String tip = '',
}) => ButtonDef(
  label: _loc(label),
  command: cmd,
  arg: arg,
  rightCommand: r,
  rightArg: rArg,
  bg: bg,
  fg: fg,
  tooltip: tip,
);

// Klassische Amiga-Palette
const int _blue = 0xff0055aa;
const int _orange = 0xffff8800;
const int _white = 0xffffffff;
const int _black = 0xff000000;
const int _grey = 0xffaaaaaa;
const int _red = 0xffcc3333;
const int _green = 0xff33aa55;
const int _cyan = 0xff22aacc;
const int _purple = 0xff8844cc;
const int _yellow = 0xffeecc22;

class Templates {
  static final List<BankTemplate> all = [
    BankTemplate(
      'classic',
      'Klassisch (Amiga-Stil)',
      'Classic (Amiga style)',
      'Die bekannte bunte Buttonbank mit zwei Reihen à acht Knöpfen.',
      'The well-known colourful bank, two rows of eight buttons.',
      () => [
        ButtonBank(
          name: 'Dateien',
          columns: 8,
          buttons: [
            _b('Kopieren|Copy', 'copy', r: 'copyas', bg: _orange, fg: _black),
            _b('Verschieben|Move', 'move', bg: _orange, fg: _black),
            _b('Umbenennen|Rename', 'rename', bg: _blue, fg: _white),
            _b('Löschen|Delete', 'delete', bg: _red, fg: _white),
            _b('Neues Verz.|MakeDir', 'makedir', bg: _grey, fg: _black),
            _b('Info|Info', 'info', r: 'dirsize', bg: _grey, fg: _black),
            _b('Lesen|Read', 'read', r: 'hexread', bg: _green, fg: _white),
            _b('Zeigen|Show', 'show', bg: _green, fg: _white),
            _b('Alle|All', 'all', r: 'toggle', bg: _white, fg: _black),
            _b('Keine|None', 'none', bg: _white, fg: _black),
            _b('Muster|Pattern', 'pattern', bg: _white, fg: _black),
            _b('Größe|GetSizes', 'dirsize', bg: _cyan, fg: _black),
            _b('Vergleich|Compare', 'compare', bg: _cyan, fg: _black),
            _b('Duplizieren|Duplicate', 'duplicate', bg: _blue, fg: _white),
            _b('Öffnen|Run', 'run', bg: _purple, fg: _white),
            _b(
              'Laufwerke|Drives',
              'drives',
              r: 'home',
              bg: _yellow,
              fg: _black,
            ),
          ],
        ),
        ButtonBank(
          name: 'Extras',
          columns: 8,
          buttons: [
            _b('Hex-Lesen|HexRead', 'hexread', bg: _green, fg: _white),
            _b('Neue Datei|New file', 'newfile', bg: _grey, fg: _black),
            _b('Filter|Filter', 'filter', bg: _white, fg: _black),
            _b('Versteckte|Hidden', 'hidden', bg: _white, fg: _black),
            _b('Tauschen|Swap', 'swap', bg: _blue, fg: _white),
            _b('Spiegeln|Mirror', 'mirror', bg: _blue, fg: _white),
            _b('Theme|Theme', 'theme', bg: _purple, fg: _white),
            _b(
              'Einstellungen|Settings',
              'settings',
              r: 'editbuttons',
              bg: _black,
              fg: _orange,
            ),
          ],
        ),
      ],
    ),
    BankTemplate(
      'minimal',
      'Modern minimal',
      'Modern minimal',
      'Eine schlanke Reihe mit den wichtigsten Funktionen. Ideal für Laptops.',
      'One slim row with the essentials. Great for laptops.',
      () => [
        ButtonBank(
          name: 'Basis',
          columns: 8,
          buttons: [
            _b('Kopieren|Copy', 'copy'),
            _b('Verschieben|Move', 'move'),
            _b('Umbenennen|Rename', 'rename'),
            _b('Löschen|Delete', 'delete'),
            _b('Neu|New', 'makedir', r: 'newfile'),
            _b('Info|Info', 'info'),
            _b('Ansehen|View', 'read', r: 'show'),
            _b('Alle|All', 'all', r: 'none'),
          ],
        ),
      ],
    ),
    BankTemplate(
      'power',
      'Power-User',
      'Power user',
      'Drei Bänke mit Shell-Befehlen für Archive, Git und Bilder (Desktop).',
      'Three banks with shell commands for archives, git and images (desktop).',
      () => [
        ...Templates.all.first.build(),
        ButtonBank(
          name: 'Shell',
          columns: 8,
          buttons: [
            _b(
              'ZIP packen|ZIP pack',
              'shell',
              arg: 'cd "{s}" && zip -r "{d}/archiv.zip" {N}',
              bg: _purple,
              fg: _white,
              tip: i18n.lang == 'de'
                  ? 'Packt die Auswahl als archiv.zip ins Ziel'
                  : 'Packs the selection as archive.zip into the destination',
            ),
            _b(
              'ZIP entp.|ZIP unpack',
              'shell',
              arg: 'unzip -o "{f}" -d "{d}"',
              bg: _purple,
              fg: _white,
            ),
            _b(
              'LhA packen|LhA pack',
              'shell',
              arg: 'cd "{s}" && lha a "{d}/archiv.lha" {N}',
              bg: _purple,
              fg: _white,
            ),
            _b(
              'LhA entp.|LhA unpack',
              'shell',
              arg: 'cd "{d}" && lha x "{f}"',
              bg: _purple,
              fg: _white,
            ),
            _b(
              'Git Status|Git status',
              'shell',
              arg: 'cd "{s}" && git status',
              bg: _red,
              fg: _white,
            ),
            _b(
              'Git Pull|Git pull',
              'shell',
              arg: 'cd "{s}" && git pull',
              bg: _red,
              fg: _white,
            ),
            _b(
              'Terminal|Terminal',
              'shell',
              arg: 'x-terminal-emulator --working-directory="{s}"',
              bg: _black,
              fg: _green,
            ),
            _b('MD5|MD5', 'shell', arg: 'md5sum {F}', bg: _grey, fg: _black),
          ],
        ),
      ],
    ),
    BankTemplate(
      'mobile',
      'Mobil kompakt',
      'Mobile compact',
      'Große Knöpfe in vier Spalten für Touch-Bedienung auf Handy und Tablet.',
      'Large buttons in four columns for touch on phones and tablets.',
      () => [
        ButtonBank(
          name: 'Touch',
          columns: 4,
          buttons: [
            _b('Kopieren|Copy', 'copy', bg: _orange, fg: _black),
            _b('Verschieben|Move', 'move', bg: _orange, fg: _black),
            _b('Löschen|Delete', 'delete', bg: _red, fg: _white),
            _b('Umbenennen|Rename', 'rename', bg: _blue, fg: _white),
            _b('Alle|All', 'all', r: 'none', bg: _white, fg: _black),
            _b('Neues Verz.|MakeDir', 'makedir', bg: _grey, fg: _black),
            _b('Ansehen|View', 'show', r: 'read', bg: _green, fg: _white),
            _b('Info|Info', 'info', bg: _grey, fg: _black),
          ],
        ),
      ],
    ),
  ];

  static BankTemplate byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
