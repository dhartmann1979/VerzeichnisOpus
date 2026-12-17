/// Button-Definitionen der frei konfigurierbaren QuickButton-Bänke.
library;

class ButtonDef {
  ButtonDef({
    required this.label,
    required this.command,
    this.arg = '',
    this.rightCommand = '',
    this.rightArg = '',
    this.tooltip = '',
    this.bg,
    this.fg,
  });

  String label;

  /// Interner Befehl (siehe [Commands]) oder `shell` für externe Kommandos.
  String command;
  String arg;

  /// Befehl für Rechtsklick / langes Drücken (wie beim Original: zwei Funktionen pro Knopf).
  String rightCommand;
  String rightArg;
  String tooltip;

  /// Farben als ARGB-Integer, `null` = Farbe aus dem Theme.
  int? bg;
  int? fg;

  ButtonDef copy() => ButtonDef.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'label': label,
        'command': command,
        if (arg.isNotEmpty) 'arg': arg,
        if (rightCommand.isNotEmpty) 'rightCommand': rightCommand,
        if (rightArg.isNotEmpty) 'rightArg': rightArg,
        if (tooltip.isNotEmpty) 'tooltip': tooltip,
        if (bg != null) 'bg': '#${bg!.toRadixString(16).padLeft(8, '0')}',
        if (fg != null) 'fg': '#${fg!.toRadixString(16).padLeft(8, '0')}',
      };

  static int? _color(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    var s = v.toString().replaceAll('#', '');
    if (s.length == 6) s = 'ff$s';
    return int.tryParse(s, radix: 16);
  }

  factory ButtonDef.fromJson(Map<String, dynamic> j) => ButtonDef(
        label: j['label']?.toString() ?? '?',
        command: j['command']?.toString() ?? 'none',
        arg: j['arg']?.toString() ?? '',
        rightCommand: j['rightCommand']?.toString() ?? '',
        rightArg: j['rightArg']?.toString() ?? '',
        tooltip: j['tooltip']?.toString() ?? '',
        bg: _color(j['bg']),
        fg: _color(j['fg']),
      );
}

class ButtonBank {
  ButtonBank({required this.name, this.columns = 8, List<ButtonDef>? buttons})
      : buttons = buttons ?? [];

  String name;
  int columns;
  List<ButtonDef> buttons;

  ButtonBank copy() => ButtonBank.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'name': name,
        'columns': columns,
        'buttons': buttons.map((b) => b.toJson()).toList(),
      };

  factory ButtonBank.fromJson(Map<String, dynamic> j) => ButtonBank(
        name: j['name']?.toString() ?? 'Bank',
        columns: (j['columns'] as num?)?.toInt().clamp(1, 16) ?? 8,
        buttons: ((j['buttons'] as List?) ?? [])
            .whereType<Map>()
            .map((m) => ButtonDef.fromJson(m.cast<String, dynamic>()))
            .toList(),
      );
}
