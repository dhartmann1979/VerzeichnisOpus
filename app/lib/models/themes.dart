/// Optische Themes. Jedes Theme beschreibt Farben, Schrift und Knopf-Stil.
library;

import 'package:material_ui/material_ui.dart';

enum BevelStyle { classic, flat, glass, neon, adwaita }

class NightTheme {
  const NightTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.panel,
    required this.listBg,
    required this.listFg,
    required this.dirFg,
    required this.selBg,
    required this.selFg,
    required this.accent,
    required this.srcColor,
    required this.destColor,
    required this.buttonBg,
    required this.buttonFg,
    required this.light,
    required this.shadow,
    this.font = 'JetBrainsMono',
    this.fontScale = 1.0,
    this.bevel = BevelStyle.classic,
    this.backgroundGradient,
    this.copperBars = false,
    this.dark = true,
    this.radius = 0,
    this.edgy = false,
  });

  final String id;
  final String name;
  final Color background;
  final Color panel;
  final Color listBg;
  final Color listFg;
  final Color dirFg;
  final Color selBg;
  final Color selFg;
  final Color accent;
  final Color srcColor;
  final Color destColor;
  final Color buttonBg;
  final Color buttonFg;
  final Color light;
  final Color shadow;
  final String font;
  final double fontScale;
  final BevelStyle bevel;
  final List<Color>? backgroundGradient;
  final bool copperBars;
  final bool dark;
  final double radius;

  /// Kantiges Tafkardarso-Design: abgeschrägte Ecken, eigene Symbole, Exo 2.
  final bool edgy;

  /// Rundung [r], im kantigen Design fast eckig.
  BorderRadius round(double r) => BorderRadius.circular(edgy ? 3 : r);

  /// Umriss für Dialoge und Menüs.
  OutlinedBorder shape(double r, {BorderSide side = BorderSide.none}) => edgy
      ? BeveledRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(r),
            bottomRight: Radius.circular(r),
          ),
          side: BorderSide(color: accent.withValues(alpha: 0.55)),
        )
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r),
          side: side,
        );

  /// Form von Auswahlchips.
  OutlinedBorder get chip =>
      edgy ? shape(7, side: BorderSide.none) : const StadiumBorder();

  /// Rot für Löschen und Fehler, auf dunklem Grund heller.
  Color get danger => edgy ? const Color(0xffff5c7a) : const Color(0xffe01b24);

  /// Grund von Dialogen und Menüs.
  Color get popup => edgy
      ? const Color(0xff0a1030)
      : dark
      ? const Color(0xff36363a)
      : Colors.white;

  /// Leichter Neonschein in Kopfzeile und Seitenleiste.
  Gradient? get headerGlow => edgy
      ? const LinearGradient(
          colors: [Color(0xff0e2468), Color(0xff070a24), Color(0xff2a0d52)],
          stops: [0, 0.45, 1],
        )
      : null;
  Gradient? get sidebarGlow => edgy
      ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff0a1540), Color(0xff070a22), Color(0xff150a34)],
        )
      : null;
}

class Themes {
  static const List<NightTheme> all = [
    NightTheme(
      id: 'wb13',
      name: 'Workbench 1.3',
      background: Color(0xff0055aa),
      panel: Color(0xff0055aa),
      listBg: Color(0xff0055aa),
      listFg: Color(0xffffffff),
      dirFg: Color(0xffff8800),
      selBg: Color(0xffff8800),
      selFg: Color(0xff000000),
      accent: Color(0xffff8800),
      srcColor: Color(0xffff8800),
      destColor: Color(0xffffffff),
      buttonBg: Color(0xff0055aa),
      buttonFg: Color(0xffffffff),
      light: Color(0xffffffff),
      shadow: Color(0xff000022),
      font: 'VT323',
      fontScale: 1.25,
    ),
    NightTheme(
      id: 'wb31',
      name: 'Workbench 3.1',
      background: Color(0xffaaaaaa),
      panel: Color(0xffaaaaaa),
      listBg: Color(0xff959595),
      listFg: Color(0xff000000),
      dirFg: Color(0xffffffff),
      selBg: Color(0xff6688bb),
      selFg: Color(0xffffffff),
      accent: Color(0xff6688bb),
      srcColor: Color(0xff6688bb),
      destColor: Color(0xff555555),
      buttonBg: Color(0xffaaaaaa),
      buttonFg: Color(0xff000000),
      light: Color(0xffffffff),
      shadow: Color(0xff000000),
      font: 'VT323',
      fontScale: 1.25,
      dark: false,
    ),
    NightTheme(
      id: 'amiga',
      name: 'Amiga Klassik',
      background: Color(0xff2b2b3a),
      panel: Color(0xff3a3a4e),
      listBg: Color(0xff000010),
      listFg: Color(0xffe8e8e8),
      dirFg: Color(0xff55ddff),
      selBg: Color(0xffffaa00),
      selFg: Color(0xff000000),
      accent: Color(0xffffaa00),
      srcColor: Color(0xff33dd66),
      destColor: Color(0xffdd3344),
      buttonBg: Color(0xff8888aa),
      buttonFg: Color(0xff000000),
      light: Color(0xffd0d0ee),
      shadow: Color(0xff101018),
      font: 'VT323',
      fontScale: 1.25,
    ),
    NightTheme(
      id: 'copper',
      name: 'Copper Sunset',
      background: Color(0xff120414),
      panel: Color(0xcc1a0820),
      listBg: Color(0xcc0d0310),
      listFg: Color(0xfff6e7ff),
      dirFg: Color(0xffffc04d),
      selBg: Color(0xffff4f8b),
      selFg: Color(0xffffffff),
      accent: Color(0xffff7a3d),
      srcColor: Color(0xffffc04d),
      destColor: Color(0xff7ad7ff),
      buttonBg: Color(0xff3a1240),
      buttonFg: Color(0xffffe9c7),
      light: Color(0xffff9f6b),
      shadow: Color(0xff07010a),
      copperBars: true,
      bevel: BevelStyle.glass,
      radius: 6,
      backgroundGradient: [
        Color(0xff1b0630),
        Color(0xff6a1240),
        Color(0xffd9480f),
        Color(0xff1b0630),
      ],
    ),
    NightTheme(
      id: 'neon',
      name: 'Neon Synthwave',
      background: Color(0xff0b0620),
      panel: Color(0xcc140b33),
      listBg: Color(0xcc070316),
      listFg: Color(0xffd9f7ff),
      dirFg: Color(0xff00f0ff),
      selBg: Color(0xffff2bd6),
      selFg: Color(0xffffffff),
      accent: Color(0xffff2bd6),
      srcColor: Color(0xff00f0ff),
      destColor: Color(0xffff2bd6),
      buttonBg: Color(0xff1a0d40),
      buttonFg: Color(0xffd9f7ff),
      light: Color(0xff00f0ff),
      shadow: Color(0xffff2bd6),
      bevel: BevelStyle.neon,
      radius: 8,
      backgroundGradient: [
        Color(0xff0b0620),
        Color(0xff26104f),
        Color(0xff0b0620),
      ],
    ),
    NightTheme(
      id: 'glass',
      name: 'Midnight Glass',
      background: Color(0xff0e1116),
      panel: Color(0x991b2230),
      listBg: Color(0x99121722),
      listFg: Color(0xffdfe6f0),
      dirFg: Color(0xff8ab4ff),
      selBg: Color(0xff3d6dff),
      selFg: Color(0xffffffff),
      accent: Color(0xff3d6dff),
      srcColor: Color(0xff4ade80),
      destColor: Color(0xfff87171),
      buttonBg: Color(0xff222b3b),
      buttonFg: Color(0xffdfe6f0),
      light: Color(0x33ffffff),
      shadow: Color(0x66000000),
      bevel: BevelStyle.glass,
      radius: 10,
      backgroundGradient: [
        Color(0xff0e1116),
        Color(0xff1a2340),
        Color(0xff0e1116),
      ],
    ),
    NightTheme(
      id: 'paper',
      name: 'Paper Light',
      background: Color(0xfff3f1ec),
      panel: Color(0xffffffff),
      listBg: Color(0xffffffff),
      listFg: Color(0xff222222),
      dirFg: Color(0xff1d4ed8),
      selBg: Color(0xffdbe5ff),
      selFg: Color(0xff0b1a40),
      accent: Color(0xff1d4ed8),
      srcColor: Color(0xff16a34a),
      destColor: Color(0xffdc2626),
      buttonBg: Color(0xffffffff),
      buttonFg: Color(0xff222222),
      light: Color(0xffffffff),
      shadow: Color(0x22000000),
      bevel: BevelStyle.flat,
      radius: 8,
      dark: false,
    ),
  ];

  /// Tafkardarso-Design: dunkel, kantig, Neonlicht. Farben wie in Farbnacht
  /// und DesktopManager.
  static NightTheme tafkardarso({Color? accent}) {
    final a = accent ?? const Color(0xff38c6ff);
    return NightTheme(
      id: 'tafkardarso',
      name: 'Tafkardarso',
      background: const Color(0xff04051a),
      panel: const Color(0xff080c28),
      listBg: const Color(0xff060820),
      listFg: const Color(0xffe6edff),
      dirFg: a,
      selBg: a.withValues(alpha: 0.26),
      selFg: const Color(0xffffffff),
      accent: a,
      srcColor: a,
      destColor: const Color(0xffc77dff),
      buttonBg: const Color(0x2e4f7dff),
      buttonFg: const Color(0xffe6edff),
      light: const Color(0x3373adff),
      shadow: const Color(0x99000000),
      font: 'IBMPlexSans',
      bevel: BevelStyle.adwaita,
      radius: 3,
      edgy: true,
    );
  }

  /// Moderner Look im Stil von GNOME/libadwaita (passt auch zu Windows 11
  /// und macOS). [accent] ist die Akzentfarbe des Systems.
  static NightTheme modern({required bool dark, Color? accent}) {
    final a = accent ?? const Color(0xff3584e4);
    return dark
        ? NightTheme(
            id: 'adwaita-dark',
            name: 'Adwaita Dunkel',
            background: const Color(0xff222226),
            panel: const Color(0xff2e2e32),
            listBg: const Color(0xff1d1d20),
            listFg: const Color(0xffffffff),
            dirFg: Color.lerp(a, Colors.white, 0.25)!,
            selBg: a.withValues(alpha: 0.32),
            selFg: const Color(0xffffffff),
            accent: Color.lerp(a, Colors.white, 0.15)!,
            srcColor: a,
            destColor: const Color(0xff9a9a9e),
            buttonBg: const Color(0x1affffff),
            buttonFg: const Color(0xffffffff),
            light: const Color(0x1fffffff),
            shadow: const Color(0x66000000),
            font: 'Inter',
            fontScale: 1.0,
            bevel: BevelStyle.adwaita,
            dark: true,
            radius: 8,
          )
        : NightTheme(
            id: 'adwaita',
            name: 'Adwaita',
            background: const Color(0xfffafafb),
            panel: const Color(0xffebebed),
            listBg: const Color(0xffffffff),
            listFg: const Color(0xff2e2e33),
            dirFg: a,
            selBg: a.withValues(alpha: 0.18),
            selFg: const Color(0xff1e1e22),
            accent: a,
            srcColor: a,
            destColor: const Color(0xff77767b),
            buttonBg: const Color(0x12000006),
            buttonFg: const Color(0xff2e2e33),
            light: const Color(0x17000006),
            shadow: const Color(0x22000000),
            font: 'Inter',
            fontScale: 1.0,
            bevel: BevelStyle.adwaita,
            dark: false,
            radius: 8,
          );
  }

  static NightTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all[2]);
}
