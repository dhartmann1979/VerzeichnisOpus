/// Persistente Einstellungen von Dateinacht.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'buttons.dart';
import 'templates.dart';

class AppConfig {
  AppConfig({
    this.themeId = 'amiga',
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
    this.layout = 'modern',
    this.appearance = 'tafkardarso',
    this.accent = 'system',
    this.showSidebar = true,
    this.dualPane = false,
    this.showToolbar = true,
    this.showButtonBank = false,
    this.gridView = false,
    this.iconSize = 96,
    this.singleClick = false,
    this.tabs = const [[], []],
    this.activeTabs = const [0, 0],
    this.servers = const [],
    this.msClientId = '',
    this.googleClientId = '',
    this.googleClientSecret = '',
    this.sidebarWidth = 232,
    this.askedDefault = false,
    this.autoUpdate = true,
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

  /// „modern“ (Datei-Explorer mit Seitenleiste und Tabs) oder „classic“ (zwei Listen).
  String layout;

  /// Modernes Layout: „tafkardarso“, „system“, „light“ oder „dark“.
  String appearance;

  /// „system“ oder „#rrggbb“.
  String accent;
  bool showSidebar;
  bool dualPane;
  bool showToolbar;
  bool showButtonBank;
  bool gridView;
  double iconSize;
  bool singleClick;
  List<List<String>> tabs;
  List<int> activeTabs;
  List<String> servers;
  String msClientId;
  String googleClientId;
  String googleClientSecret;
  double sidebarWidth;

  /// Wurde schon gefragt, ob Dateinacht GNOME Dateien ersetzen soll?
  bool askedDefault;

  /// Beim Start und stündlich nach Updates suchen, laden und prüfen.
  bool autoUpdate;

  bool get modern => layout != 'classic';

  Map<String, dynamic> toJson() => {
    'version': 2,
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
    'layout': layout,
    'appearance': appearance,
    'accent': accent,
    'showSidebar': showSidebar,
    'dualPane': dualPane,
    'showToolbar': showToolbar,
    'showButtonBank': showButtonBank,
    'gridView': gridView,
    'iconSize': iconSize,
    'singleClick': singleClick,
    'tabs': tabs,
    'activeTabs': activeTabs,
    'servers': servers,
    'msClientId': msClientId,
    'googleClientId': googleClientId,
    'googleClientSecret': googleClientSecret,
    'sidebarWidth': sidebarWidth,
    'askedDefault': askedDefault,
    'autoUpdate': autoUpdate,
  };

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    T v<T>(String k, T d) => j[k] is T ? j[k] as T : d;
    double dv(String k, double d) => (j[k] as num?)?.toDouble() ?? d;
    final banks = ((j['banks'] as List?) ?? [])
        .whereType<Map>()
        .map((m) => ButtonBank.fromJson(m.cast<String, dynamic>()))
        .toList();
    return AppConfig(
      themeId: v('themeId', 'amiga'),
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
      bookmarks: ((j['bookmarks'] as List?) ?? [])
          .map((e) => e.toString())
          .toList(),
      banks: banks.isEmpty ? null : banks,
      layout: v('layout', 'modern'),
      appearance: v('appearance', 'tafkardarso'),
      accent: v('accent', 'system'),
      showSidebar: v('showSidebar', true),
      dualPane: v('dualPane', false),
      showToolbar: v('showToolbar', true),
      showButtonBank: v('showButtonBank', false),
      gridView: v('gridView', false),
      iconSize: dv('iconSize', 96).clamp(48, 256),
      singleClick: v('singleClick', false),
      tabs: [
        for (final l in ((j['tabs'] as List?) ?? [[], []]).take(2))
          (l as List).map((e) => '$e').toList(),
      ],
      activeTabs: ((j['activeTabs'] as List?) ?? [0, 0])
          .map((e) => (e as num).toInt())
          .toList(),
      servers: ((j['servers'] as List?) ?? []).map((e) => '$e').toList(),
      msClientId: v('msClientId', ''),
      googleClientId: v('googleClientId', ''),
      googleClientSecret: v('googleClientSecret', ''),
      sidebarWidth: dv('sidebarWidth', 232).clamp(160, 400),
      askedDefault: v('askedDefault', false),
      autoUpdate: v('autoUpdate', true),
    );
  }
}

class ConfigStore {
  static String? overrideDir;

  static Future<String> dir() async {
    final dir = overrideDir ?? (await getApplicationSupportDirectory()).path;
    await Directory(dir).create(recursive: true);
    return dir;
  }

  static Future<File> _file() async =>
      File(p.join(await dir(), 'dateinacht.json'));

  /// Bis 0.4 hieß die App VerzeichnisOpus. Einstellungen und Cloud-Konten
  /// werden einmalig übernommen, der alte Ordner bleibt unverändert.
  static Future<bool> _importLegacy(File target) async {
    if (overrideDir != null) return false;
    final parent = target.parent.parent; // Windows: %APPDATA%\\<Firma>
    const names = ['VerzeichnisOpus', 'verzeichnis_opus', 'verzeichnisOpus'];
    for (final d in [
      for (final n in names) p.join(parent.path, 'de.verzeichnisopus.$n'),
      for (final n in names)
        p.join(parent.parent.path, 'de.verzeichnisopus', n),
    ]) {
      if (await importLegacyFrom(Directory(d), target)) return true;
    }
    return false;
  }

  static Future<bool> importLegacyFrom(Directory old, File target) async {
    if (!await File(p.join(old.path, 'verzeichnisopus.json')).exists()) {
      return false;
    }
    await for (final f in old.list()) {
      if (f is! File || f.path.endsWith('.tmp')) continue;
      final name = p.basename(f.path);
      final to = name == 'verzeichnisopus.json'
          ? target.path
          : p.join(target.parent.path, name);
      if (!await File(to).exists()) await f.copy(to);
    }
    return true;
  }

  static Future<AppConfig> load() async {
    try {
      final f = await _file();
      final migrated = !await f.exists() && await _importLegacy(f);
      if (await f.exists()) {
        final c = AppConfig.fromJson(
          jsonDecode(await f.readAsString()) as Map<String, dynamic>,
        );
        // Nach dem Umstieg einmal das neue Design zeigen
        if (migrated) c.appearance = 'tafkardarso';
        return c;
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
      await tmp.writeAsString(
        const JsonEncoder.withIndent('  ').convert(c.toJson()),
      );
      await tmp.rename(f.path);
    } catch (_) {}
  }
}
