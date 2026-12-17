/// Kleine Dialoge im Opus-Stil.
library;

import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/themes.dart';
import 'effects.dart';

class OpusDialog extends StatelessWidget {
  const OpusDialog({
    super.key,
    required this.theme,
    required this.title,
    required this.child,
    this.actions = const [],
    this.width = 460,
  });
  final OpusTheme theme;
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final th = theme;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Container(
          decoration: opusFrame(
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
                  style: opusText(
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

Color _onAccent(OpusTheme th) =>
    th.accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

Widget dlgButton(
  OpusTheme th,
  String label,
  VoidCallback onTap, {
  bool primary = false,
}) => SizedBox(
  width: 120,
  child: OpusButton(
    theme: th,
    label: label,
    onTap: onTap,
    bg: primary ? th.accent : null,
    fg: primary ? _onAccent(th) : null,
  ),
);

Future<String?> askText(
  BuildContext context,
  OpusTheme th,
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
    builder: (ctx) => OpusDialog(
      theme: th,
      title: title,
      actions: [
        dlgButton(th, t('cancel'), () => Navigator.pop(ctx)),
        dlgButton(th, t('ok'), () => Navigator.pop(ctx, c.text), primary: true),
      ],
      child: TextField(
        controller: c,
        autofocus: true,
        style: opusText(th),
        cursorColor: th.accent,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: opusText(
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
        ),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
    ),
  );
}

Future<bool> confirm(
  BuildContext context,
  OpusTheme th,
  String title,
  String text,
) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => OpusDialog(
      theme: th,
      title: title,
      actions: [
        dlgButton(th, t('no'), () => Navigator.pop(ctx, false)),
        dlgButton(th, t('yes'), () => Navigator.pop(ctx, true), primary: true),
      ],
      child: SingleChildScrollView(child: Text(text, style: opusText(th))),
    ),
  );
  return r ?? false;
}

Future<void> inform(
  BuildContext context,
  OpusTheme th,
  String title,
  Widget body, {
  double width = 460,
}) => showDialog<void>(
  context: context,
  builder: (ctx) => OpusDialog(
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
  OpusTheme th,
  String title,
  String text,
  List<(String, T)> options,
) => showDialog<T>(
  context: context,
  barrierDismissible: false,
  builder: (ctx) => OpusDialog(
    theme: th,
    title: title,
    width: 560,
    actions: [
      for (final (label, v) in options)
        dlgButton(th, label, () => Navigator.pop(ctx, v)),
    ],
    child: Text(text, style: opusText(th)),
  ),
);
