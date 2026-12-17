/// Eine Ansichtshälfte mit mehreren Tabs. Jeder Tab ist eine eigene Liste.
library;

import 'package:material_ui/material_ui.dart';

import 'lister.dart';

class PaneState extends ChangeNotifier {
  PaneState(this.tabs, {int active = 0})
    : active = active.clamp(0, tabs.length - 1);

  final List<ListerState> tabs;
  int active;

  ListerState get current => tabs[active];

  void select(int i) {
    if (i == active || i < 0 || i >= tabs.length) return;
    active = i;
    notifyListeners();
  }

  void add(ListerState l, {bool activate = true, int? at}) {
    final idx = (at ?? active + 1).clamp(0, tabs.length);
    tabs.insert(idx, l);
    if (activate) active = idx;
    notifyListeners();
  }

  /// Schließt einen Tab; der letzte Tab bleibt immer offen.
  ListerState? close(int i) {
    if (tabs.length <= 1) return null;
    final l = tabs.removeAt(i);
    if (active >= tabs.length) active = tabs.length - 1;
    if (i < active) active--;
    notifyListeners();
    return l;
  }

  void move(int from, int to) {
    if (from == to) return;
    final cur = current;
    final l = tabs.removeAt(from);
    tabs.insert(to.clamp(0, tabs.length), l);
    active = tabs.indexOf(cur);
    notifyListeners();
  }
}
