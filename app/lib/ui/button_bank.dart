/// Die Buttonbank am unteren Rand – das Herzstück von Opus.
library;

import 'package:material_ui/material_ui.dart';

import '../models/buttons.dart';
import '../models/themes.dart';
import 'effects.dart';

class ButtonBankView extends StatelessWidget {
  const ButtonBankView({
    super.key,
    required this.theme,
    required this.bank,
    required this.height,
    required this.onPress,
    this.scale = 1.0,
    this.columnsOverride,
    this.editMode = false,
    this.selectedIndex,
  });

  final OpusTheme theme;
  final ButtonBank bank;
  final double height;
  final double scale;
  final int? columnsOverride;
  final bool editMode;
  final int? selectedIndex;
  final void Function(int index, ButtonDef b, bool secondary) onPress;

  @override
  Widget build(BuildContext context) {
    final cols = (columnsOverride ?? bank.columns).clamp(1, 16);
    final rows = <Widget>[];
    for (var r = 0; r * cols < bank.buttons.length; r++) {
      final cells = <Widget>[];
      for (var c = 0; c < cols; c++) {
        final i = r * cols + c;
        if (i < bank.buttons.length) {
          final b = bank.buttons[i];
          Widget btn = OpusButton(
            theme: theme,
            label: b.label,
            bg: b.bg != null ? Color(b.bg!) : null,
            fg: b.fg != null ? Color(b.fg!) : null,
            tooltip: editMode ? null : _tooltip(b),
            height: height,
            fontSize: 13 * scale,
            onTap: () => onPress(i, b, false),
            onSecondary: editMode
                ? null
                : (b.rightCommand.isEmpty ? null : () => onPress(i, b, true)),
          );
          if (editMode && selectedIndex == i) {
            btn = Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.accent, width: 2),
              ),
              child: btn,
            );
          }
          cells.add(
            Expanded(
              child: Padding(padding: const EdgeInsets.all(1.5), child: btn),
            ),
          );
        } else {
          cells.add(const Expanded(child: SizedBox()));
        }
      }
      rows.add(Row(children: cells));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  String _tooltip(ButtonDef b) {
    if (b.tooltip.isNotEmpty) return b.tooltip;
    return b.rightCommand.isEmpty ? '' : '◀ ${b.command}   ▶ ${b.rightCommand}';
  }
}
