/// Globaler Zustand: Konfiguration, beide Listen, Statuszeile.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../i18n.dart' as i18n;
import '../models/config.dart';
import '../models/themes.dart';
import '../services/fs.dart';
import 'lister.dart';

class AppState extends ChangeNotifier {
  AppState(this.config);

  AppConfig config;
  late final List<ListerState> listers;
  int source = 0;
  String message = '';
  double? progress; // null = keine Operation aktiv
  bool cancelRequested = false;
  int mobileTab = 0;
  Timer? _saveTimer;

  OpusTheme get theme => Themes.byId(config.themeId);
  ListerState get src => listers[source];
  ListerState get dst => listers[1 - source];

  Future<void> init({String? left, String? right}) async {
    i18n.lang = config.language;
    final start = await Fs.defaultStart();
    String pick(String? explicit, String saved) =>
        explicit ?? (config.rememberPaths && saved.isNotEmpty ? saved : start);
    listers = [
      ListerState(pick(left, config.leftPath)),
      ListerState(pick(right, config.rightPath)),
    ];
    for (final l in listers) {
      _applyListerOptions(l);
      l.addListener(_onListerChanged);
      await l.open(l.path, pushHistory: false);
      if (l.error != null && l.path != start) {
        await l.open(start, pushHistory: false);
      }
    }
    message = i18n.t('ready');
  }

  void _applyListerOptions(ListerState l) {
    l.showHidden = config.showHidden;
    l.dirsFirst = config.dirsFirst;
  }

  void _onListerChanged() {
    config.leftPath = listers[0].path;
    config.rightPath = listers[1].path;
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
    for (final l in listers) {
      _applyListerOptions(l);
      l.reapply();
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
    for (final l in listers) {
      await l.refresh();
    }
  }
}
