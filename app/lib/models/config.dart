/// Persistente Einstellungen von VerzeichnisOpus.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'buttons.dart';
import 'templates.dart';

class AppConfig {
  AppConfig({
    this.themeId = 'opus4',
    this.language = 'de',
    this.uiScale = 1.0,
    this.showHidden = false,
    this.dirsFirst = true,
    this.confirmDelete = true,
    this.confirmOverwrite = true,
    this.crtEffect = false,
    this.crtIntensity = 0.25,
    this.doubleClickOpen = true,
    this.showDateColumn = true,
    this.showSizeColumn = true,
    this.buttonHeight = 30,
    this.leftPath = '',
    this.rightPath = '',
    this.rememberPaths = true,
    this.activeBank = 0,
    this.bookmarks = const [],
    List<ButtonBank>? banks,
  }) : banks = banks ?? Templates.byId('classic').build();

  String themeId;
  String language;
  double uiScale;
  bool showHidden;
  bool dirsFirst;
  bool confirmDelete;
  bool confirmOverwrite;
  bool crtEffect;
  double crtIntensity;
  bool doubleClickOpen;
  bool showDateColumn;
  bool showSizeColumn;
  double buttonHeight;
  String leftPath;
  String rightPath;
  bool rememberPaths;
  int activeBank;
  List<String> bookmarks;
  List<ButtonBank> banks;

  Map<String, dynamic> toJson() => {
        'version': 1,
        'themeId': themeId,
        'language': language,
        'uiScale': uiScale,
        'showHidden': showHidden,
        'dirsFirst': dirsFirst,
        'confirmDelete': confirmDelete,
        'confirmOverwrite': confirmOverwrite,
        'crtEffect': crtEffect,
        'crtIntensity': crtIntensity,
        'doubleClickOpen': doubleClickOpen,
        'showDateColumn': showDateColumn,
        'showSizeColumn': showSizeColumn,
        'buttonHeight': buttonHeight,
        'leftPath': leftPath,
        'rightPath': rightPath,
        'rememberPaths': rememberPaths,
        'activeBank': activeBank,
        'bookmarks': bookmarks,
        'banks': banks.map((b) => b.toJson()).toList(),
      };

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    T v<T>(String k, T d) => j[k] is T ? j[k] as T : d;
    double dv(String k, double d) => (j[k] as num?)?.toDouble() ?? d;
    final banks = ((j['banks'] as List?) ?? [])
        .whereType<Map>()
        .map((m) => ButtonBank.fromJson(m.cast<String, dynamic>()))
        .toList();
    return AppConfig(
      themeId: v('themeId', 'opus4'),
      language: v('language', 'de'),
      uiScale: dv('uiScale', 1.0).clamp(0.7, 2.0),
      showHidden: v('showHidden', false),
      dirsFirst: v('dirsFirst', true),
      confirmDelete: v('confirmDelete', true),
      confirmOverwrite: v('confirmOverwrite', true),
      crtEffect: v('crtEffect', false),
      crtIntensity: dv('crtIntensity', 0.25).clamp(0.0, 1.0),
      doubleClickOpen: v('doubleClickOpen', true),
      showDateColumn: v('showDateColumn', true),
      showSizeColumn: v('showSizeColumn', true),
      buttonHeight: dv('buttonHeight', 30).clamp(20, 80),
      leftPath: v('leftPath', ''),
      rightPath: v('rightPath', ''),
      rememberPaths: v('rememberPaths', true),
      activeBank: v('activeBank', 0),
      bookmarks: ((j['bookmarks'] as List?) ?? []).map((e) => e.toString()).toList(),
      banks: banks.isEmpty ? null : banks,
    );
  }
}

class ConfigStore {
  static String? overrideDir;

  static Future<File> _file() async {
    final dir = overrideDir ?? (await getApplicationSupportDirectory()).path;
    await Directory(dir).create(recursive: true);
    return File(p.join(dir, 'verzeichnisopus.json'));
  }

  static Future<AppConfig> load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        return AppConfig.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
      }
    } catch (_) {
      // Defekte Konfiguration: mit Standardwerten starten.
    }
    return AppConfig();
  }

  static Future<void> save(AppConfig c) async {
    try {
      final f = await _file();
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(c.toJson()));
      await tmp.rename(f.path);
    } catch (_) {}
  }
}
