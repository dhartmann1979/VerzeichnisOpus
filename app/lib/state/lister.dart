/// Zustand einer Dateiliste (links oder rechts).
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../services/fs.dart';
import '../services/vfs.dart';

enum SortKey { name, size, date, ext }

class ListerState extends ChangeNotifier {
  ListerState(this.path);

  String path;
  List<Entry> _all = [];
  List<Entry> entries = [];
  final Set<String> selected = {};
  String? error;
  bool loading = false;
  String filter = '';
  SortKey sort = SortKey.name;
  bool descending = false;
  final List<String> history = [];
  int? lastClicked;
  final ScrollController scroll = ScrollController();

  bool showHidden = false;
  bool dirsFirst = true;

  /// Ansicht dieses Tabs: Liste oder Kacheln.
  bool grid = false;
  final List<String> forwardHistory = [];

  // Suche
  String searchQuery = '';
  bool searching = false;
  bool get isSearch => searchQuery.isNotEmpty;
  int _searchToken = 0;

  bool get isVirtual => Vfs.isVirtual(path);

  Future<void> open(String newPath, {bool pushHistory = true}) async {
    var target = Fs.expand(newPath);
    if (target.startsWith('file://')) target = Uri.parse(target).toFilePath();
    loading = true;
    _searchToken++;
    searchQuery = '';
    searching = false;
    notifyListeners();
    try {
      if (Vfs.needsMount(target)) target = await Vfs.resolve(target);
      final list = await Vfs.list(target) ?? await Fs.list(target);
      if (pushHistory && target != path) {
        history.add(path);
        forwardHistory.clear();
        if (history.length > 50) history.removeAt(0);
      }
      final previous = path;
      path = target;
      _all = list;
      error = null;
      selected.clear();
      lastClicked = null;
      _apply();
      if (scroll.hasClients) {
        // Beim Wechsel nach oben in die Liste: auf alten Ordner springen
        final idx = entries.indexWhere((e) => e.path == previous);
        scroll.jumpTo(
          idx > 0 ? (idx * 22.0).clamp(0, scroll.position.maxScrollExtent) : 0,
        );
      }
    } catch (e) {
      error = e is FileSystemException
          ? (e.osError?.message ?? e.message)
          : '$e';
      if (path != target) {
        // Pfad bleibt, Fehler wird angezeigt
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    final keep = Set<String>.from(selected);
    final offset = scroll.hasClients ? scroll.offset : 0.0;
    await open(path, pushHistory: false);
    selected.addAll(keep.where((s) => entries.any((e) => e.path == s)));
    if (scroll.hasClients) {
      scroll.jumpTo(offset.clamp(0, scroll.position.maxScrollExtent));
    }
    notifyListeners();
  }

  Future<void> parent() async {
    final up = Vfs.parent(path);
    if (up != path) await open(up);
  }

  Future<void> back() async {
    if (history.isEmpty) return;
    final cur = path;
    await open(history.removeLast(), pushHistory: false);
    forwardHistory.add(cur);
  }

  Future<void> forward() async {
    if (forwardHistory.isEmpty) return;
    final cur = path;
    await open(forwardHistory.removeLast(), pushHistory: false);
    history.add(cur);
  }

  /// Sucht rekursiv ab dem aktuellen Ordner (Name enthält / Platzhalter).
  Future<void> search(String query) async {
    final q = query.trim();
    final token = ++_searchToken;
    if (q.isEmpty) {
      searchQuery = '';
      searching = false;
      await open(path, pushHistory: false);
      return;
    }
    searchQuery = q;
    searching = true;
    _all = [];
    _apply();
    notifyListeners();
    if (isVirtual) {
      // Virtuelle Orte: nur im aktuellen Ordner filtern
      final list = await Vfs.list(path) ?? [];
      if (token != _searchToken) return;
      _all = list.where((e) => _hit(e.name, q)).toList();
      searching = false;
      _apply();
      notifyListeners();
      return;
    }
    final found = <Entry>[];
    var last = DateTime.now();
    try {
      await for (final e in Directory(
        path,
      ).list(recursive: true, followLinks: false).handleError((_) {})) {
        if (token != _searchToken) return;
        final name = p.basename(e.path);
        if (!showHidden &&
            p
                .split(p.relative(e.path, from: path))
                .any((s) => s.startsWith('.'))) {
          continue;
        }
        if (!_hit(name, q)) continue;
        try {
          final st = await e.stat();
          found.add(
            Entry(
              e.path,
              st.type == FileSystemEntityType.directory,
              st.size,
              st.modified,
              where: p.relative(p.dirname(e.path), from: path),
            ),
          );
        } catch (_) {}
        if (DateTime.now().difference(last).inMilliseconds > 250) {
          last = DateTime.now();
          _all = List.of(found);
          _apply();
          notifyListeners();
        }
        if (found.length >= 5000) break;
      }
    } catch (_) {}
    if (token != _searchToken) return;
    _all = found;
    searching = false;
    _apply();
    notifyListeners();
  }

  static bool _hit(String name, String q) => q.contains('*') || q.contains('?')
      ? Fs.matches(name, q)
      : name.toLowerCase().contains(q.toLowerCase());

  void setSort(SortKey k) {
    if (sort == k) {
      descending = !descending;
    } else {
      sort = k;
      descending = false;
    }
    _apply();
    notifyListeners();
  }

  void setFilter(String f) {
    filter = f;
    _apply();
    notifyListeners();
  }

  void reapply() {
    _apply();
    notifyListeners();
  }

  void _apply() {
    var l = _all.where((e) => showHidden || !e.hidden || isSearch).toList();
    if (filter.isNotEmpty) {
      l = l.where((e) => e.isDir || Fs.matches(e.name, filter)).toList();
    }
    int cmp(Entry a, Entry b) {
      if (dirsFirst && a.isDir != b.isDir) return a.isDir ? -1 : 1;
      int r;
      switch (sort) {
        case SortKey.name:
          r = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case SortKey.size:
          r = (a.dirSize ?? a.size).compareTo(b.dirSize ?? b.size);
        case SortKey.date:
          r = a.modified.compareTo(b.modified);
        case SortKey.ext:
          r = a.ext.compareTo(b.ext);
          if (r == 0) r = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      return descending ? -r : r;
    }

    l.sort(cmp);
    entries = l;
    selected.removeWhere((s) => !l.any((e) => e.path == s));
  }

  // Auswahl
  void toggle(int index, {bool range = false, bool exclusive = false}) {
    final e = entries[index];
    if (range && lastClicked != null) {
      final a = lastClicked!.clamp(0, entries.length - 1), b = index;
      final lo = a < b ? a : b, hi = a < b ? b : a;
      for (var i = lo; i <= hi; i++) {
        selected.add(entries[i].path);
      }
    } else if (exclusive) {
      selected
        ..clear()
        ..add(e.path);
    } else if (!selected.remove(e.path)) {
      selected.add(e.path);
    }
    lastClicked = index;
    notifyListeners();
  }

  void selectAll() {
    selected.addAll(entries.map((e) => e.path));
    notifyListeners();
  }

  void selectNone() {
    selected.clear();
    notifyListeners();
  }

  void invert() {
    final all = entries.map((e) => e.path).toSet();
    final now = all.difference(selected);
    selected
      ..clear()
      ..addAll(now);
    notifyListeners();
  }

  int selectPattern(String pattern) {
    var n = 0;
    for (final e in entries) {
      if (Fs.matches(e.name, pattern)) {
        selected.add(e.path);
        n++;
      }
    }
    notifyListeners();
    return n;
  }

  List<Entry> get selection =>
      entries.where((e) => selected.contains(e.path)).toList();

  ({int dirs, int files, int selDirs, int selFiles, int bytes, int selBytes})
  get stats {
    var d = 0, f = 0, sd = 0, sf = 0, b = 0, sb = 0;
    for (final e in entries) {
      final size = e.dirSize ?? e.size;
      final sel = selected.contains(e.path);
      if (e.isDir) {
        d++;
        if (sel) sd++;
      } else {
        f++;
        if (sel) sf++;
      }
      b += size;
      if (sel) sb += size;
    }
    return (
      dirs: d,
      files: f,
      selDirs: sd,
      selFiles: sf,
      bytes: b,
      selBytes: sb,
    );
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }
}
