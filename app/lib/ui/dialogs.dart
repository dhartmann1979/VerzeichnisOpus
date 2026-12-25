/// Kleine Dialoge im Stil des Themes.
library;

import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/themes.dart';
import 'effects.dart';
import 'night_icon.dart';

class NightDialog extends StatelessWidget {
  const NightDialog({
    super.key,
    required this.theme,
    required this.title,
    required this.child,
    this.actions = const [],
    this.width = 460,
  });
  final NightTheme theme;
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final th = theme;
    if (th.bevel == BevelStyle.adwaita) return _adwaita(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Container(
          decoration: nightFrame(
            th,
            fill: th.panel.withValues(alpha: 1),
            highlight: true,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [th.accent, th.accent.withValues(alpha: 0.6)],
                  ),
                  borderRadius: th.radius > 0
                      ? BorderRadius.vertical(top: Radius.circular(th.radius))
                      : null,
                ),
                child: Text(
                  title,
                  style: nightText(
                    th,
                    size: 14,
                    color: _onAccent(th),
                    weight: FontWeight.bold,
                  ),
                ),
              ),
              Flexible(
                child: Padding(padding: const EdgeInsets.all(14), child: child),
              ),
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: actions,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on NightDialog {
  /// Dialog im Stil von libadwaita: abgerundet, Titel zentriert, Knöpfe als Pillen.
  Widget _adwaita(BuildContext context) {
    final th = theme;
    return Dialog(
      backgroundColor: th.popup,
      elevation: 24,
      shadowColor: Colors.black54,
      shape: th.shape(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: nightText(th, size: 17, weight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
                child: DefaultTextStyle.merge(
                  style: nightText(th, size: 14),
                  child: child,
                ),
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Color _onAccent(NightTheme th) =>
    th.accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

Widget dlgButton(
  NightTheme th,
  String label,
  VoidCallback onTap, {
  bool primary = false,
}) => SizedBox(
  width: th.bevel == BevelStyle.adwaita ? 136 : 120,
  child: NightButton(
    theme: th,
    label: label,
    onTap: onTap,
    height: th.bevel == BevelStyle.adwaita ? 38 : 30,
    fontSize: th.bevel == BevelStyle.adwaita ? 14 : 13,
    bg: primary ? th.accent : null,
    fg: primary ? _onAccent(th) : null,
  ),
);

Future<String?> askText(
  BuildContext context,
  NightTheme th,
  String title, {
  String initial = '',
  String label = '',
  bool selectBase = false,
}) {
  final c = TextEditingController(text: initial);
  if (selectBase) {
    final dot = initial.lastIndexOf('.');
    c.selection = TextSelection(
      baseOffset: 0,
      extentOffset: dot > 0 ? dot : initial.length,
    );
  } else {
    c.selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  }
  return showDialog<String>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: title,
      actions: [
        dlgButton(th, t('cancel'), () => Navigator.pop(ctx)),
        dlgButton(th, t('ok'), () => Navigator.pop(ctx, c.text), primary: true),
      ],
      child: TextField(
        controller: c,
        autofocus: true,
        style: nightText(th),
        cursorColor: th.accent,
        decoration: fieldDecoration(th, label),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
    ),
  );
}

/// Wie [confirm], mit eigenen Beschriftungen für Ja und Nein.
Future<bool> confirmChoice(
  BuildContext context,
  NightTheme th,
  String title,
  String text, {
  required String yes,
  required String no,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: title,
      actions: [
        dlgButton(th, no, () => Navigator.pop(ctx, false)),
        dlgButton(th, yes, () => Navigator.pop(ctx, true), primary: true),
      ],
      child: Text(text, style: nightText(th)),
    ),
  );
  return r ?? false;
}

Future<bool> confirm(
  BuildContext context,
  NightTheme th,
  String title,
  String text,
) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: title,
      actions: [
        dlgButton(th, t('no'), () => Navigator.pop(ctx, false)),
        dlgButton(th, t('yes'), () => Navigator.pop(ctx, true), primary: true),
      ],
      child: SingleChildScrollView(child: Text(text, style: nightText(th))),
    ),
  );
  return r ?? false;
}

Future<void> inform(
  BuildContext context,
  NightTheme th,
  String title,
  Widget body, {
  double width = 460,
}) => showDialog<void>(
  context: context,
  builder: (ctx) => NightDialog(
    theme: th,
    title: title,
    width: width,
    actions: [
      dlgButton(th, t('close'), () => Navigator.pop(ctx), primary: true),
    ],
    child: body,
  ),
);

Future<T?> choose<T>(
  BuildContext context,
  NightTheme th,
  String title,
  String text,
  List<(String, T)> options,
) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  builder: (ctx) => NightDialog(
    theme: th,
    title: title,
    width: 560,
    actions: [
      for (final (label, v) in options)
        dlgButton(th, label, () => Navigator.pop(ctx, v)),
    ],
    child: Text(text, style: nightText(th)),
  ),
);

/// Eingabefeld-Stil passend zum Theme (Adwaita: gefülltes, abgerundetes Feld).
InputDecoration fieldDecoration(
  NightTheme th,
  String label, {
  IconData? icon,
  String? hint,
}) {
  if (th.bevel == BevelStyle.adwaita) {
    return InputDecoration(
      labelText: label.isEmpty ? null : label,
      hintText: hint,
      prefixIcon: icon == null
          ? null
          : NightIcon(icon, size: 18, color: th.listFg.withValues(alpha: 0.6)),
      isDense: true,
      filled: true,
      fillColor: th.buttonBg,
      labelStyle: nightText(
        th,
        size: 13,
        color: th.listFg.withValues(alpha: 0.6),
      ),
      hintStyle: nightText(
        th,
        size: 13,
        color: th.listFg.withValues(alpha: 0.45),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: th.accent.withValues(alpha: 0.6),
          width: 2,
        ),
      ),
    );
  }
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null
        ? null
        : NightIcon(icon, size: 18, color: th.listFg),
    labelStyle: nightText(
      th,
      size: 12,
      color: th.listFg.withValues(alpha: 0.7),
    ),
    enabledBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: th.listFg.withValues(alpha: 0.4)),
    ),
    focusedBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: th.accent),
    ),
  );
}
