/// Optische Bausteine: Amiga-Bevel-Knöpfe, Copper-Hintergrund, Scanlines.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/themes.dart';
import 'night_icon.dart';

TextStyle nightText(
  NightTheme th, {
  double size = 14,
  Color? color,
  FontWeight? weight,
}) => TextStyle(
  // Überschriften im Tafkardarso-Design: Exo 2, fett und kursiv
  fontFamily: _display(th, weight) ? 'Exo2' : th.font,
  fontStyle: _display(th, weight) ? FontStyle.italic : null,
  fontSize: size * th.fontScale,
  color: color ?? th.listFg,
  fontWeight: weight,
  height: 1.1,
);

bool _display(NightTheme th, FontWeight? w) =>
    th.edgy && w != null && w.value >= 700;

/// Hintergrund mit Verlauf und optionalen „Copper-Bars“ wie in Amiga-Demos.
class NightBackground extends StatelessWidget {
  const NightBackground({super.key, required this.theme, required this.child});
  final NightTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final g = theme.backgroundGradient;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.background,
        gradient: g == null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: g,
              ),
      ),
      child: theme.copperBars
          ? CustomPaint(painter: _CopperPainter(), child: child)
          : child,
    );
  }
}

class _CopperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Weiche horizontale Farbbänder, wie sie der Copper-Chip zeilenweise gesetzt hat.
    const bands = [
      Color(0xffff4f8b),
      Color(0xffff7a3d),
      Color(0xffffc04d),
      Color(0xff7ad7ff),
      Color(0xff8a5cff),
    ];
    for (var i = 0; i < bands.length; i++) {
      final y = size.height * (0.08 + i * 0.19);
      final rect = Rect.fromLTWH(0, y - 18, size.width, 36);
      final paint = Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            bands[i].withValues(alpha: 0),
            bands[i].withValues(alpha: 0.22),
            bands[i].withValues(alpha: 0),
          ],
          [0, 0.5, 1],
        );
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Scanlines und leichte Vignette wie auf einem 1084S-Monitor.
class CrtOverlay extends StatelessWidget {
  const CrtOverlay({super.key, required this.intensity});
  final double intensity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(painter: _CrtPainter(intensity), size: Size.infinite),
  );
}

class _CrtPainter extends CustomPainter {
  _CrtPainter(this.intensity);
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.black.withValues(alpha: 0.35 * intensity);
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    final vignette = Paint()
      ..shader = ui.Gradient.radial(
        size.center(Offset.zero),
        math.max(size.width, size.height) * 0.75,
        [Colors.transparent, Colors.black.withValues(alpha: 0.55 * intensity)],
        [0.6, 1],
      );
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _CrtPainter old) => old.intensity != intensity;
}

/// Ein Rahmen im jeweiligen Theme-Stil (3D-Bevel, flach, Glas oder Neon).
BoxDecoration nightFrame(
  NightTheme th, {
  Color? fill,
  bool recessed = false,
  bool highlight = false,
}) {
  final color = fill ?? th.panel;
  switch (th.bevel) {
    case BevelStyle.classic:
      final tl = recessed ? th.shadow : th.light;
      final br = recessed ? th.light : th.shadow;
      return BoxDecoration(
        color: color,
        border: Border(
          top: BorderSide(color: tl, width: 1.5),
          left: BorderSide(color: tl, width: 1.5),
          bottom: BorderSide(color: br, width: 1.5),
          right: BorderSide(color: br, width: 1.5),
        ),
      );
    case BevelStyle.adwaita:
      return BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(th.radius),
        border: Border.all(color: highlight ? th.accent : th.light),
        boxShadow: recessed || !highlight
            ? null
            : [
                BoxShadow(
                  color: th.shadow,
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
      );
    case BevelStyle.flat:
      return BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(th.radius),
        border: Border.all(
          color: highlight ? th.accent : const Color(0x1f000000),
        ),
        boxShadow: recessed
            ? null
            : [
                BoxShadow(
                  color: th.shadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      );
    case BevelStyle.glass:
      return BoxDecoration(
        borderRadius: BorderRadius.circular(th.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.10)!, color],
        ),
        border: Border.all(
          color: highlight ? th.accent : th.light,
          width: highlight ? 1.5 : 1,
        ),
        boxShadow: recessed
            ? null
            : [
                BoxShadow(
                  color: th.shadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      );
    case BevelStyle.neon:
      final glow = highlight ? th.accent : th.light;
      return BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(th.radius),
        border: Border.all(color: glow.withValues(alpha: 0.9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: highlight ? 0.7 : 0.35),
            blurRadius: highlight ? 14 : 8,
          ),
        ],
      );
  }
}

/// Knopf im Stil des Themes mit Links- und Rechtsklick-Funktion.
class NightButton extends StatefulWidget {
  const NightButton({
    super.key,
    required this.theme,
    required this.label,
    this.onTap,
    this.onSecondary,
    this.bg,
    this.fg,
    this.tooltip,
    this.height = 30,
    this.fontSize = 13,
    this.icon,
    this.dense = false,
  });

  final NightTheme theme;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onSecondary;
  final Color? bg;
  final Color? fg;
  final String? tooltip;
  final double height;
  final double fontSize;
  final IconData? icon;
  final bool dense;

  @override
  State<NightButton> createState() => _NightButtonState();
}

class _NightButtonState extends State<NightButton> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    var bg = widget.bg ?? th.buttonBg;
    final adw = th.bevel == BevelStyle.adwaita;
    if (adw && (_hover || _down)) {
      bg = Color.alphaBlend(
        th.listFg.withValues(alpha: _down ? 0.14 : 0.07),
        bg,
      );
    } else if (_hover && th.bevel != BevelStyle.classic) {
      bg = Color.lerp(bg, th.accent, 0.18)!;
    }
    final fg = widget.fg ?? th.buttonFg;
    final child = Container(
      height: widget.height,
      padding: EdgeInsets.symmetric(horizontal: widget.dense ? 4 : 6),
      alignment: Alignment.center,
      decoration: adw
          ? th.edgy
                ? ShapeDecoration(
                    color: bg,
                    shape: th.shape(widget.height >= 30 ? 8 : 5),
                  )
                : BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                  )
          : nightFrame(
              th,
              fill: _down ? Color.lerp(bg, Colors.black, 0.2) : bg,
              recessed: _down,
              highlight: _hover,
            ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null)
            NightIcon(widget.icon, size: widget.fontSize + 3, color: fg),
          if (widget.icon != null && widget.label.isNotEmpty)
            const SizedBox(width: 4),
          if (widget.label.isNotEmpty)
            Flexible(
              child: Text(
                widget.label,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: nightText(
                  th,
                  size: widget.fontSize,
                  color: fg,
                  weight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
    Widget w = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        onSecondaryTap: widget.onSecondary,
        onLongPress: widget.onSecondary,
        child: child,
      ),
    );
    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      w = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 600),
        child: w,
      );
    }
    return w;
  }
}

/// Schriftzug „DATEINACHT“: im Tafkardarso-Design zweifarbig mit Neonverlauf.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.theme, this.size = 14});
  final NightTheme theme;
  final double size;

  @override
  Widget build(BuildContext context) {
    final st = nightText(theme, size: size, weight: FontWeight.w800);
    if (!theme.edgy) {
      return Text('Dateinacht', overflow: TextOverflow.ellipsis, style: st);
    }
    Widget part(String s, Gradient g) => ShaderMask(
      shaderCallback: g.createShader,
      child: Padding(
        // Platz für den Überhang der kursiven Schrift
        padding: EdgeInsets.only(right: size * 0.06),
        child: Text(s, style: st.copyWith(color: Colors.white)),
      ),
    );
    return Semantics(
      label: 'Dateinacht',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            part(
              'DATEI',
              const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xfff1f8ff), Color(0xff8fcdfb)],
              ),
            ),
            part(
              'NACHT',
              const LinearGradient(
                colors: [
                  Color(0xff46d4ff),
                  Color(0xff5b7bff),
                  Color(0xffd64bff),
                ],
                stops: [0, 0.55, 1],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
