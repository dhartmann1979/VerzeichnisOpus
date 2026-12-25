/// Globaler Zustand: Konfiguration, beide Listen, Statuszeile.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../i18n.dart' as i18n;
import '../models/config.dart';
import '../models/themes.dart';
import '../services/fs.dart';
import '../services/system.dart';
import 'lister.dart';
import 'pane.dart';

/// Zwischenablage für Dateien (Ausschneiden/Kopieren/Einfügen).
class FileClipboard {
  FileClipboard(this.paths, {required this.cut});
  final List<String> paths;
  final bool cut;
}

class AppState extends ChangeNotifier {
  AppState(this.config);

  AppConfig config;
  late final List<PaneState> panes;
  int source = 0;
  FileClipboard? clipboard;
  SystemLook look = SystemLook();

  /// Die aktiven Tabs beider Hälften (für Befehle und klassisches Layout).
  List<ListerState> get listers => [panes[0].current, panes[1].current];
  String message = '';
  double? progress; // null = keine Operation aktiv
  bool cancelRequested = false;
  int mobileTab = 0;
  Timer? _saveTimer;

  Color? get _ownAccent => config.accent.startsWith('#')
      ? Color(int.parse('ff${config.accent.substring(1)}', radix: 16))
      : null;

  NightTheme get theme => !config.modern
      ? Themes.byId(config.themeId)
      : config.appearance == 'tafkardarso'
      ? Themes.tafkardarso(accent: _ownAccent)
      : Themes.modern(
          dark: switch (config.appearance) {
            'dark' => true,
            'light' => false,
            _ => look.dark ?? false,
          },
          accent:
              _ownAccent ?? (look.accent != null ? Color(look.accent!) : null),
        );

  /// Im modernen Layout mit nur einer Hälfte ist das Ziel der aktive Tab
  /// selbst; Kopieren/Verschieben laufen dann über die Zwischenablage.
  bool get singlePane => config.modern && !config.dualPane;
  ListerState get src => listers[source];
  ListerState get dst => listers[1 - source];

  Future<void> init({String? left, String? right}) async {
    i18n.lang = config.language;
    final start = await Fs.defaultStart();
    String pick(String? explicit, String saved) =>
        explicit ?? (config.rememberPaths && saved.isNotEmpty ? saved : start);
    look = await SystemService.look();
    panes = [];
    for (var i = 0; i < 2; i++) {
      final explicit = i == 0 ? left : right;
      final saved = config.tabs.length > i ? config.tabs[i] : <String>[];
      final paths = explicit != null
          ? [explicit]
          : (config.rememberPaths && saved.isNotEmpty
                ? saved
                : [pick(null, i == 0 ? config.leftPath : config.rightPath)]);
      final tabs = <ListerState>[];
      for (final path in paths) {
        tabs.add(await _newLister(path, start));
      }
      final act = explicit != null || config.activeTabs.length <= i
          ? 0
          : config.activeTabs[i];
      final pane = PaneState(tabs, active: act);
      pane.addListener(_onListerChanged);
      panes.add(pane);
    }
    message = i18n.t('ready');
  }

  Future<ListerState> _newLister(String path, [String? fallback]) async {
    final l = ListerState(path)..grid = config.gridView;
    _applyListerOptions(l);
    l.addListener(_onListerChanged);
    await l.open(l.path, pushHistory: false);
    if (l.error != null && fallback != null && l.path != fallback) {
      await l.open(fallback, pushHistory: false);
    }
    return l;
  }

  /// Öffnet einen neuen Tab in der Hälfte [pane] (Standard: aktive Hälfte).
  Future<void> newTab(String path, {int? pane, bool activate = true}) async {
    final i = pane ?? source;
    final l = await _newLister(path);
    panes[i].add(l, activate: activate, at: panes[i].tabs.length);
  }

  void closeTab(int pane, int index) {
    final l = panes[pane].close(index);
    l?.removeListener(_onListerChanged);
    l?.dispose();
  }

  Future<void> reloadLook() async {
    look = await SystemService.look();
    notifyListeners();
  }

  void _applyListerOptions(ListerState l) {
    l.showHidden = config.showHidden;
    l.dirsFirst = config.dirsFirst;
  }

  void _onListerChanged() {
    if (panes.length < 2) return;
    config.leftPath = listers[0].path;
    config.rightPath = listers[1].path;
    config.tabs = [
      for (final pn in panes)
        pn.tabs
            .map((l) => l.path)
            .where((s) => !s.startsWith('network://'))
            .toList(),
    ];
    config.activeTabs = [for (final pn in panes) pn.active];
    scheduleSave();
    notifyListeners();
  }

  void setSource(int i) {
    if (source == i) return;
    source = i;
    notifyListeners();
  }

  void say(String m) {
    message = m;
    notifyListeners();
  }

  void setProgress(double? v, [String? m]) {
    progress = v;
    if (m != null) message = m;
    notifyListeners();
  }

  void updateConfig(void Function(AppConfig c) change) {
    change(config);
    i18n.lang = config.language;
    for (final pn in panes) {
      for (final l in pn.tabs) {
        _applyListerOptions(l);
        l.reapply();
      }
    }
    scheduleSave();
    notifyListeners();
  }

  void replaceConfig(AppConfig c) {
    config = c;
    updateConfig((_) {});
  }

  void scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(
      const Duration(milliseconds: 600),
      () => ConfigStore.save(config),
    );
  }

  Future<void> refreshAll() async {
    final seen = <ListerState>{};
    for (final l in listers) {
      if (seen.add(l) && !l.isSearch) await l.refresh();
    }
    // Andere Tabs mit demselben Ordner ebenfalls auffrischen
    for (final pn in panes) {
      for (final l in pn.tabs) {
        if (!seen.contains(l) && listers.any((x) => x.path == l.path)) {
          seen.add(l);
          await l.refresh();
        }
      }
    }
  }
}
