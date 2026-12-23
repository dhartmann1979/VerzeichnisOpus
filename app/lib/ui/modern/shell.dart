/// Modernes Hauptfenster: Headerbar, Seitenleiste, Tabs, Symbolleiste,
/// eine oder zwei Ansichten, Statusleiste und optional die QuickButtons.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart' show kMiddleMouseButton;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n.dart';
import '../../models/themes.dart';
import '../../services/remote.dart';
import '../../services/executor.dart';
import '../../services/fs.dart';
import '../../services/system.dart';
import '../../services/update.dart';
import '../../services/vfs.dart';
import '../../state/app_state.dart';
import '../../state/lister.dart';
import '../button_bank.dart';
import '../dialogs.dart';
import '../effects.dart';
import '../platform_channel.dart';
import 'actions.dart';
import 'connect_dialogs.dart';
import 'file_view.dart';
import 'sidebar.dart';
import 'widgets.dart';

class ModernHome extends StatefulWidget {
  const ModernHome({super.key, required this.app, this.startAction});
  final AppState app;
  final String? startAction;

  @override
  State<ModernHome> createState() => _ModernHomeState();
}

class _ModernHomeState extends State<ModernHome> {
  late final Executor exec = Executor(widget.app);
  late final FileActions actions = FileActions(widget.app, exec);
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _rootFocus = FocusNode(debugLabel: 'root');
  bool _searchOpen = false;
  bool _editPath = false;
  final _pathCtrl = TextEditingController();
  final _pathFocus = FocusNode(debugLabel: 'path');

  void _startEditPath() {
    setState(() {
      _editPath = true;
      _searchOpen = false;
      _pathFor = null;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _pathFocus.requestFocus(),
    );
  }

  String? _pathFor;
  Timer? _debounce;
  Timer? _msgTimer;
  String _lastMsg = '';

  AppState get app => widget.app;
  OpusTheme get th => app.theme;
  ListerState get cur => app.src;

  /// Ein Update ist geladen und geprüft: nachfragen und installieren.
  Future<void> _offerUpdate(UpdateInfo info) async {
    if (!mounted) return;
    final u = UpdateService.instance;
    final inApp = u.canInstallInApp;
    final yes = await confirmChoice(
      context,
      th,
      t('updDlgTitle', {'v': info.version}),
      t(inApp ? 'updDlgText' : 'updDlgTextPage', {'v': info.version}),
      yes: t(inApp ? 'updInstall' : 'updOpenPage'),
      no: t('updLater'),
    );
    if (!yes) return;
    if (!inApp) {
      await SystemService.openUrl(info.pageUrl);
      return;
    }
    final e = await u.install();
    if (e != null) app.say(t('error', {'e': e}));
  }

  /// Einmalig unter GNOME/Linux fragen, ob VerzeichnisOpus GNOME Dateien
  /// als Standard-Dateimanager ersetzen soll.
  Future<void> _askDefaultFileManager() async {
    if (!Platform.isLinux ||
        app.config.askedDefault ||
        widget.startAction != null ||
        Platform.environment['VO_NO_DEFAULT_PROMPT'] == '1') {
      return;
    }
    app.updateConfig((c) => c.askedDefault = true);
    if (await SystemService.isDefaultFileManager() || !mounted) return;
    final yes = await confirmChoice(
      context,
      th,
      t('askDefaultTitle'),
      t('askDefaultText'),
      yes: t('askDefaultYes'),
      no: t('askDefaultNo'),
    );
    if (!yes) return;
    final r = await SystemService.makeDefaultFileManager();
    app.say(r == 'ok' ? t('defaultFmDone') : t('error', {'e': r}));
  }

  @override
  void initState() {
    super.initState();
    Vfs.askCredentials = (url, err) => askCredentials(context, th, url, err);
    SystemService.onOpenRequest((paths) async {
      for (final p in paths) {
        await app.newTab(p);
      }
    });
    UpdateService.instance.onReady = _offerUpdate;
    app.addListener(_onApp);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (Platform.isAndroid) {
        await ensureAndroidStoragePermission(context, app);
      }
      await _askDefaultFileManager();
      if (widget.startAction != null && mounted) {
        await _startAction(widget.startAction!);
      }
    });
  }

  Future<void> _startAction(String a) async {
    if (a.startsWith('search:')) {
      setState(() => _searchOpen = true);
      _search.text = a.substring(7);
      await cur.search(a.substring(7));
      return;
    }
    switch (a) {
      case 'network':
        await cur.open(Vfs.network);
      case 'connect':
        await showConnectDialog(context, app, open: cur.open);
      case 'cloud':
        await showAddCloudDialog(context, app);
      case 'properties':
        await actions.properties(context);
      case 'shortcuts':
        _showShortcuts();
      case 'mainmenu':
        _mainMenu(Offset(MediaQuery.sizeOf(context).width - 120, 44));
      default:
        await exec.run(context, a);
    }
  }

  void _onApp() {
    // Statusmeldungen nach ein paar Sekunden ausblenden
    if (app.message != _lastMsg) {
      _lastMsg = app.message;
      _msgTimer?.cancel();
      _msgTimer = Timer(const Duration(seconds: 6), () {
        if (mounted && app.progress == null && app.message == _lastMsg) {
          app.say('');
        }
      });
    }
  }

  @override
  void dispose() {
    UpdateService.instance.onReady = (i) =>
        app.say(t('updReadySay', {'v': i.version}));
    app.removeListener(_onApp);
    _search.dispose();
    _pathCtrl.dispose();
    _pathFocus.dispose();
    _searchFocus.dispose();
    _rootFocus.dispose();
    _debounce?.cancel();
    _msgTimer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- Befehle

  void _toggleSearch([bool? open]) {
    setState(() {
      _searchOpen = open ?? !_searchOpen;
      _editPath = false;
    });
    if (_searchOpen) {
      _search.text = cur.searchQuery;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _searchFocus.requestFocus(),
      );
    } else {
      _search.clear();
      if (cur.isSearch) cur.search('');
      _rootFocus.requestFocus();
    }
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () => cur.search(q));
  }

  void _setGrid(bool grid) {
    cur.grid = grid;
    app.updateConfig((c) => c.gridView = grid);
  }

  void _zoom(double d) => app.updateConfig((c) {
    c.iconSize = (c.iconSize + d).clamp(48, 256);
    if (!cur.grid) {
      cur.grid = true;
      c.gridView = true;
    }
  });

  Future<void> _closeTab([int? i]) async {
    final pn = app.panes[app.source];
    app.closeTab(app.source, i ?? pn.active);
  }

  Map<ShortcutActivator, VoidCallback> get _shortcuts {
    final mac = Platform.isMacOS;
    SingleActivator k(
      LogicalKeyboardKey key, {
      bool shift = false,
      bool alt = false,
    }) =>
        SingleActivator(key, control: !mac, meta: mac, shift: shift, alt: alt);
    return {
      k(LogicalKeyboardKey.keyT): () => app.newTab(
        cur.isVirtual && !RemoteFs.isRemote(cur.path) ? Fs.home() : cur.path,
      ),
      k(LogicalKeyboardKey.keyW): _closeTab,
      const SingleActivator(LogicalKeyboardKey.tab, control: true): () {
        final pn = app.panes[app.source];
        pn.select((pn.active + 1) % pn.tabs.length);
      },
      const SingleActivator(
        LogicalKeyboardKey.tab,
        control: true,
        shift: true,
      ): () {
        final pn = app.panes[app.source];
        pn.select((pn.active - 1 + pn.tabs.length) % pn.tabs.length);
      },
      k(LogicalKeyboardKey.keyL): _startEditPath,
      k(LogicalKeyboardKey.keyF): () => _toggleSearch(true),
      const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): cur.back,
      const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true):
          cur.forward,
      const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): cur.parent,
      const SingleActivator(LogicalKeyboardKey.backspace): cur.parent,
      const SingleActivator(LogicalKeyboardKey.f5): () => app.refreshAll(),
      k(LogicalKeyboardKey.keyR): () => app.refreshAll(),
      k(LogicalKeyboardKey.keyC): () => actions.copy(),
      k(LogicalKeyboardKey.keyX): () => actions.copy(cut: true),
      k(LogicalKeyboardKey.keyV): () => actions.paste(context),
      k(LogicalKeyboardKey.keyA): cur.selectAll,
      k(LogicalKeyboardKey.keyI): () => actions.properties(context),
      k(LogicalKeyboardKey.keyH): () =>
          app.updateConfig((c) => c.showHidden = !c.showHidden),
      k(LogicalKeyboardKey.keyD): () => actions.bookmark(),
      k(LogicalKeyboardKey.keyN, shift: true): () => actions.newFolder(context),
      k(LogicalKeyboardKey.digit1): () => _setGrid(false),
      k(LogicalKeyboardKey.digit2): () => _setGrid(true),
      k(LogicalKeyboardKey.equal): () => _zoom(16),
      k(LogicalKeyboardKey.add): () => _zoom(16),
      k(LogicalKeyboardKey.minus): () => _zoom(-16),
      k(LogicalKeyboardKey.comma): () => exec.run(context, 'settings'),
      const SingleActivator(LogicalKeyboardKey.delete): () =>
          actions.trash(context),
      const SingleActivator(LogicalKeyboardKey.delete, shift: true): () =>
          actions.trash(context, permanent: true),
      const SingleActivator(LogicalKeyboardKey.f2): () =>
          actions.rename(context),
      const SingleActivator(LogicalKeyboardKey.f3): () =>
          app.updateConfig((c) => c.dualPane = !c.dualPane),
      const SingleActivator(LogicalKeyboardKey.f9): () =>
          app.updateConfig((c) => c.showSidebar = !c.showSidebar),
      const SingleActivator(LogicalKeyboardKey.f4): () =>
          SystemService.terminal(cur.path),
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (app.progress != null) {
          app.cancelRequested = true;
        } else if (_searchOpen) {
          _toggleSearch(false);
        } else if (_editPath) {
          setState(() {
            _editPath = false;
            _pathFor = null;
          });
        } else {
          cur.selectNone();
        }
      },
    };
  }

  // ----------------------------------------------------------------- Bau

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.panes[0], app.panes[1], cur]),
      builder: (context, _) {
        return CallbackShortcuts(
          bindings: _shortcuts,
          child: Focus(
            focusNode: _rootFocus,
            autofocus: true,
            child: LayoutBuilder(
              builder: (context, c) =>
                  c.maxWidth < 760 ? _mobile(c) : _desktop(c),
            ),
          ),
        );
      },
    );
  }

  Widget _desktop(BoxConstraints c) {
    final cfg = app.config;
    final sidebarW = cfg.sidebarWidth;
    final showSidebar = cfg.showSidebar;
    return Scaffold(
      backgroundColor: th.background,
      body: Column(
        children: [
          _headerBar(sidebarW, showSidebar),
          if (cfg.showToolbar) _toolbar(),
          Expanded(
            child: Row(
              children: [
                if (showSidebar) ...[
                  SizedBox(
                    width: sidebarW,
                    child: Sidebar(app: app, actions: actions),
                  ),
                  _resizer(),
                ],
                Expanded(child: _panes()),
              ],
            ),
          ),
          if (cfg.showButtonBank) _bank(),
          _statusBar(),
        ],
      ),
    );
  }

  Widget _resizer() => MouseRegion(
    cursor: SystemMouseCursors.resizeLeftRight,
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (d) => app.updateConfig(
        (c) => c.sidebarWidth = (c.sidebarWidth + d.delta.dx).clamp(160, 400),
      ),
      child: Container(
        width: 1,
        color: th.light,
        margin: const EdgeInsets.symmetric(horizontal: 0),
      ),
    ),
  );

  // ----------------------------------------------------------- Headerbar

  Widget _headerBar(double sidebarW, bool showSidebar) {
    final dual = app.config.dualPane;
    return windowDrag(
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: th.background,
          border: Border(bottom: BorderSide(color: th.light)),
        ),
        child: Row(
          children: [
            // Bereich über der Seitenleiste
            Container(
              width: showSidebar ? sidebarW + 1 : null,
              height: 48,
              color: showSidebar ? th.panel : null,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  WindowButtons(
                    theme: th,
                    layout: app.look.buttonLayout,
                    left: true,
                  ),
                  AdwIconButton(
                    theme: th,
                    icon: Icons.view_sidebar_rounded,
                    tooltip: '${t('sidebar')} (F9)',
                    active: showSidebar,
                    onTap: () =>
                        app.updateConfig((c) => c.showSidebar = !c.showSidebar),
                  ),
                  if (showSidebar) ...[
                    const SizedBox(width: 8),
                    Image.asset(
                      'assets/icon/icon_256.png',
                      width: 22,
                      height: 22,
                      filterQuality: FilterQuality.medium,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'VerzeichnisOpus',
                        overflow: TextOverflow.ellipsis,
                        style: opusText(th, size: 14, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            AdwIconButton(
              theme: th,
              icon: Icons.arrow_back_rounded,
              tooltip: '${t('back')} (Alt+←)',
              onTap: cur.history.isEmpty ? null : cur.back,
            ),
            AdwIconButton(
              theme: th,
              icon: Icons.arrow_forward_rounded,
              tooltip: '${t('forward')} (Alt+→)',
              onTap: cur.forwardHistory.isEmpty ? null : cur.forward,
            ),
            AdwIconButton(
              theme: th,
              icon: Icons.arrow_upward_rounded,
              tooltip: '${t('parent')} (Alt+↑)',
              onTap: Vfs.parent(cur.path) == cur.path ? null : cur.parent,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: _searchOpen
                      ? _searchField()
                      : dual
                      ? Text(
                          Vfs.title(cur.path, t),
                          textAlign: TextAlign.center,
                          style: opusText(
                            th,
                            size: 14,
                            weight: FontWeight.w700,
                          ),
                        )
                      : _pathBar(cur, big: true),
                ),
              ),
            ),
            const SizedBox(width: 6),
            AdwIconButton(
              theme: th,
              icon: Icons.search_rounded,
              tooltip: '${t('search')} (Strg+F)',
              active: _searchOpen,
              onTap: _toggleSearch,
            ),
            const SizedBox(width: 4),
            AdwToggleGroup(
              theme: th,
              items: [
                (Icons.view_list_rounded, '${t('viewList')} (Strg+1)'),
                (Icons.grid_view_rounded, '${t('viewGrid')} (Strg+2)'),
              ],
              selected: cur.grid ? 1 : 0,
              onSelect: (i) => _setGrid(i == 1),
            ),
            const SizedBox(width: 4),
            AdwIconButton(
              theme: th,
              icon: Icons.vertical_split_rounded,
              tooltip: '${t('splitView')} (F3)',
              active: dual,
              onTap: () => app.updateConfig((c) => c.dualPane = !c.dualPane),
            ),
            Builder(
              builder: (bctx) => AdwIconButton(
                theme: th,
                icon: Icons.menu_rounded,
                tooltip: t('mainMenu'),
                onTap: () {
                  final box = bctx.findRenderObject() as RenderBox;
                  _mainMenu(box.localToGlobal(Offset(0, box.size.height + 4)));
                },
              ),
            ),
            const SizedBox(width: 6),
            WindowButtons(theme: th, layout: app.look.buttonLayout),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }

  void _mainMenu(Offset pos) {
    final cfg = app.config;
    showAdwMenu(context, th, pos, [
      MenuItemDef(
        t('newWindowTab'),
        Icons.tab_rounded,
        () => app.newTab(Fs.home()),
        shortcut: 'Strg+T',
      ),
      MenuItemDef(
        t('connectServer'),
        Icons.add_link_rounded,
        () => showConnectDialog(context, app, open: cur.open),
      ),
      MenuItemDef(
        t('addCloud'),
        Icons.cloud_rounded,
        () => showAddCloudDialog(context, app),
      ),
      const MenuItemDef.divider(),
      MenuItemDef(
        cfg.showToolbar ? t('hideToolbar') : t('showToolbar'),
        Icons.build_rounded,
        () => app.updateConfig((c) => c.showToolbar = !c.showToolbar),
      ),
      MenuItemDef(
        cfg.showButtonBank ? t('hideButtons') : t('showButtons'),
        Icons.smart_button_rounded,
        () => app.updateConfig((c) => c.showButtonBank = !c.showButtonBank),
      ),
      MenuItemDef(
        cfg.showHidden ? t('hideHidden') : t('showHidden'),
        Icons.visibility_rounded,
        () => app.updateConfig((c) => c.showHidden = !c.showHidden),
        shortcut: 'Strg+H',
      ),
      MenuItemDef(
        t('appearanceMenu', {'v': t('appearance_${cfg.appearance}')}),
        Icons.contrast_rounded,
        () {
          const order = ['system', 'light', 'dark'];
          app.updateConfig(
            (c) => c.appearance =
                order[(order.indexOf(c.appearance) + 1) % order.length],
          );
        },
      ),
      MenuItemDef(
        t('classicLayout'),
        Icons.view_column_rounded,
        () => app.updateConfig((c) => c.layout = 'classic'),
      ),
      const MenuItemDef.divider(),
      MenuItemDef(
        t('editButtons'),
        Icons.tune_rounded,
        () => exec.run(context, 'editbuttons'),
      ),
      MenuItemDef(
        t('settings'),
        Icons.settings_rounded,
        () => exec.run(context, 'settings'),
        shortcut: 'Strg+,',
      ),
      MenuItemDef(t('shortcutsMenu'), Icons.keyboard_rounded, _showShortcuts),
      MenuItemDef(
        t('about'),
        Icons.info_rounded,
        () => exec.run(context, 'about'),
      ),
    ]);
  }

  void _showShortcuts() {
    const rows = [
      ('Strg+T / Strg+W', 'scNewCloseTab'),
      ('Strg+Tab', 'scNextTab'),
      ('Strg+L', 'scLocation'),
      ('Strg+F', 'scSearch'),
      ('Alt+← / Alt+→ / Alt+↑', 'scNav'),
      ('Strg+C / X / V', 'scClipboard'),
      ('Entf / Umschalt+Entf', 'scDelete'),
      ('F2', 'scRename'),
      ('Strg+Umschalt+N', 'scNewFolder'),
      ('Strg+1 / Strg+2', 'scView'),
      ('Strg+ + / Strg+ −', 'scZoom'),
      ('Strg+H', 'scHidden'),
      ('Strg+I', 'scProps'),
      ('Strg+D', 'scBookmark'),
      ('F3', 'scSplit'),
      ('F4', 'scTerminal'),
      ('F9', 'scSidebar'),
      ('Mittelklick', 'scMiddle'),
      ('Umschalt beim Ziehen', 'scDragMove'),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: th.dark ? const Color(0xff36363a) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t('shortcutsMenu'),
                  style: opusText(th, size: 17, weight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final (keys, k) in rows)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t(k),
                                  style: opusText(th, size: 13.5),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: th.buttonBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  keys,
                                  style: opusText(
                                    th,
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchField() => SizedBox(
    height: 36,
    child: TextField(
      controller: _search,
      focusNode: _searchFocus,
      style: opusText(th, size: 14),
      onChanged: _onSearch,
      onSubmitted: (q) => cur.search(q),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: th.buttonBg,
        hintText: t('searchIn', {'name': Vfs.title(cur.path, t)}),
        hintStyle: opusText(
          th,
          size: 14,
          color: th.listFg.withValues(alpha: 0.45),
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 18,
          color: th.listFg.withValues(alpha: 0.6),
        ),
        suffixIcon: cur.searching
            ? const Padding(
                padding: EdgeInsets.all(10),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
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
      ),
    ),
  );

  /// Brotkrumen-Pfad: Klick auf einen Teil springt hin, Klick daneben
  /// (oder Strg+L) macht ihn editierbar.
  Widget _pathBar(ListerState l, {bool big = false}) {
    final h = big ? 36.0 : 30.0;
    if (_editPath && l == cur) {
      final c = _pathCtrl;
      if (_pathFor != l.path) {
        _pathFor = l.path;
        c.text = l.path;
        c.selection = TextSelection(baseOffset: 0, extentOffset: l.path.length);
      }
      return SizedBox(
        height: h,
        child: TextField(
          controller: c,
          focusNode: _pathFocus,
          style: opusText(th, size: 13.5),
          onSubmitted: (v) async {
            setState(() {
              _editPath = false;
              _pathFor = null;
            });
            await l.open(v);
            if (l.error != null) app.say(t('noAccess', {'e': l.error}));
          },
          onTapOutside: (_) => setState(() => _editPath = false),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: th.buttonBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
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
          ),
        ),
      );
    }
    final crumbs = Vfs.crumbs(l.path, t);
    final ctrl = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ctrl.hasClients) ctrl.jumpTo(ctrl.position.maxScrollExtent);
    });
    return GestureDetector(
      onTap: () {
        app.setSource(app.panes.indexWhere((pn) => pn.current == l));
        _startEditPath();
      },
      child: Container(
        height: h,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: th.buttonBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                _placeIcon(l.path),
                size: 16,
                color: th.listFg.withValues(alpha: 0.7),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: ctrl,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < crumbs.length; i++) ...[
                      if (i > 0)
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: th.listFg.withValues(alpha: 0.4),
                        ),
                      _Crumb(
                        theme: th,
                        label: crumbs[i].$1,
                        last: i == crumbs.length - 1,
                        onTap: () => l.open(crumbs[i].$2),
                        onDrop:
                            Vfs.isVirtual(crumbs[i].$2) &&
                                !RemoteFs.isRemote(crumbs[i].$2)
                            ? null
                            : (paths) => actions.transfer(
                                context,
                                paths,
                                crumbs[i].$2,
                                move: HardwareKeyboard.instance.isShiftPressed,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (l.isSearch)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Chip2(t('searchChip', {'q': l.searchQuery}), theme: th),
              ),
          ],
        ),
      ),
    );
  }

  IconData _placeIcon(String path) {
    if (Vfs.isRecent(path)) return Icons.schedule_rounded;
    if (Vfs.isNetwork(path) ||
        Vfs.isRemoteUrl(path) ||
        path.contains('/gvfs/')) {
      return Icons.lan_rounded;
    }
    if (RemoteFs.isRemote(path)) return Icons.cloud_rounded;
    if (path == Fs.home() || path.startsWith(Fs.home())) {
      return Icons.home_rounded;
    }
    return Icons.computer_rounded;
  }

  // ----------------------------------------------------------- Symbolleiste

  Widget _toolbar() {
    final sel = cur.selection;
    final has = sel.isNotEmpty;
    final cloud = RemoteFs.isRemote(cur.path);
    final virt =
        Vfs.isNetwork(cur.path) ||
        Vfs.isRecent(cur.path) ||
        Vfs.isRemoteUrl(cur.path);
    final clip = app.clipboard?.paths.isNotEmpty ?? false;
    Widget btn(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      bool showLabel = true,
      Color? color,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: _ToolButton(
        theme: th,
        icon: icon,
        label: showLabel ? label : null,
        tooltip: label,
        onTap: onTap,
        color: color,
      ),
    );
    const sep = SizedBox(
      width: 10,
      child: Center(
        child: SizedBox(height: 20, child: VerticalDivider(width: 1)),
      ),
    );
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: th.background,
        border: Border(bottom: BorderSide(color: th.light)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final labels = c.maxWidth > 1100;
          return Row(
            children: [
              btn(
                Icons.create_new_folder_rounded,
                t('newFolder'),
                virt ? null : () => actions.newFolder(context),
              ),
              sep,
              btn(
                Icons.content_cut_rounded,
                t('cut'),
                has && !virt ? () => actions.copy(cut: true) : null,
                showLabel: labels,
              ),
              btn(
                Icons.content_copy_rounded,
                t('copy'),
                has && !virt ? () => actions.copy() : null,
                showLabel: labels,
              ),
              btn(
                Icons.content_paste_rounded,
                t('paste'),
                clip && !virt ? () => actions.paste(context) : null,
                showLabel: labels,
              ),
              btn(
                Icons.drive_file_rename_outline_rounded,
                t('rename'),
                has && !virt ? () => actions.rename(context) : null,
                showLabel: labels,
              ),
              btn(
                Icons.delete_rounded,
                t('delete'),
                has && !virt ? () => actions.trash(context) : null,
                showLabel: labels,
              ),
              sep,
              if (!cloud && !virt) ...[
                btn(
                  Icons.folder_zip_rounded,
                  t('compress'),
                  has ? () => actions.compress(context) : null,
                  showLabel: labels,
                ),
                if (has && sel.any(FileActions.canExtract))
                  btn(
                    Icons.unarchive_rounded,
                    t('extractHere'),
                    () => actions.extract(context),
                    showLabel: labels,
                  ),
              ],
              btn(
                Icons.info_outline_rounded,
                t('properties'),
                () => actions.properties(context),
                showLabel: labels,
              ),
              const Spacer(),
              Builder(
                builder: (bctx) => btn(Icons.sort_rounded, t('sortBy'), () {
                  final box = bctx.findRenderObject() as RenderBox;
                  final pos = box.localToGlobal(Offset(0, box.size.height));
                  MenuItemDef sortItem(String label, SortKey k) => MenuItemDef(
                    label,
                    cur.sort == k
                        ? (cur.descending
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded)
                        : Icons.circle_outlined,
                    () => cur.setSort(k),
                  );
                  showAdwMenu(context, th, pos, [
                    sortItem(t('name'), SortKey.name),
                    sortItem(t('size'), SortKey.size),
                    sortItem(t('modified'), SortKey.date),
                    sortItem(t('type'), SortKey.ext),
                    const MenuItemDef.divider(),
                    MenuItemDef(
                      t('dirsFirst'),
                      app.config.dirsFirst
                          ? Icons.check_rounded
                          : Icons.circle_outlined,
                      () => app.updateConfig((c) => c.dirsFirst = !c.dirsFirst),
                    ),
                  ]);
                }, showLabel: labels),
              ),
              btn(
                app.config.showHidden
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                t('hiddenFiles'),
                () => app.updateConfig((c) => c.showHidden = !c.showHidden),
                showLabel: false,
              ),
              if (SystemService.isDesktop && !cloud && !virt)
                btn(
                  Icons.terminal_rounded,
                  t('openTerminal'),
                  () => SystemService.terminal(cur.path),
                  showLabel: false,
                ),
              btn(
                Icons.refresh_rounded,
                t('refresh'),
                () => app.refreshAll(),
                showLabel: false,
              ),
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------- Ansichten

  Widget _panes() {
    if (!app.config.dualPane) return _pane(app.source);
    return Row(
      children: [
        Expanded(child: _pane(0)),
        Container(width: 1, color: th.light),
        Expanded(child: _pane(1)),
      ],
    );
  }

  Widget _pane(int i) {
    final pn = app.panes[i];
    final dual = app.config.dualPane;
    final active = app.source == i;
    return ListenableBuilder(
      listenable: Listenable.merge([pn, pn.current]),
      builder: (context, _) {
        final l = pn.current;
        return Listener(
          onPointerDown: (_) => app.setSource(i),
          child: Column(
            children: [
              _tabStrip(i),
              if (dual)
                Container(
                  color: th.background,
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 22,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: active ? th.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Expanded(child: _pathBar(l)),
                    ],
                  ),
                ),
              Expanded(
                child: FileView(
                  key: ValueKey(l),
                  app: app,
                  lister: l,
                  pane: i,
                  actions: actions,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabStrip(int paneIndex) {
    final pn = app.panes[paneIndex];
    return Container(
      height: 38,
      color: th.background,
      padding: const EdgeInsets.fromLTRB(6, 5, 6, 0),
      child: Row(
        children: [
          Expanded(
            child: ReorderableListView.builder(
              scrollDirection: Axis.horizontal,
              buildDefaultDragHandles: false,
              itemCount: pn.tabs.length,
              onReorderItem: (a, b) => pn.move(a, b),
              proxyDecorator: (child, _, _) =>
                  Material(color: Colors.transparent, child: child),
              itemBuilder: (context, j) {
                final l = pn.tabs[j];
                return ReorderableDragStartListener(
                  key: ObjectKey(l),
                  index: j,
                  child: _TabChip(
                    theme: th,
                    lister: l,
                    selected: j == pn.active,
                    activePane: app.source == paneIndex,
                    canClose: pn.tabs.length > 1,
                    icon: _placeIcon(l.path),
                    onTap: () {
                      app.setSource(paneIndex);
                      pn.select(j);
                    },
                    onClose: () => app.closeTab(paneIndex, j),
                    onDrop: (paths) => actions.transfer(
                      context,
                      paths,
                      l.path,
                      move: HardwareKeyboard.instance.isShiftPressed,
                    ),
                  ),
                );
              },
            ),
          ),
          AdwIconButton(
            theme: th,
            icon: Icons.add_rounded,
            size: 28,
            iconSize: 18,
            tooltip: '${t('newTab')} (Strg+T)',
            onTap: () {
              app.setSource(paneIndex);
              final l = pn.current;
              app.newTab(
                l.isVirtual && !RemoteFs.isRemote(l.path) ? Fs.home() : l.path,
                pane: paneIndex,
              );
            },
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ QuickButtons

  Widget _bank() {
    final banks = app.config.banks;
    if (banks.isEmpty) return const SizedBox();
    final idx = app.config.activeBank.clamp(0, banks.length - 1);
    return Container(
      decoration: BoxDecoration(
        color: th.panel,
        border: Border(top: BorderSide(color: th.light)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Column(
        children: [
          if (banks.length > 1)
            SizedBox(
              height: 28,
              child: Row(
                children: [
                  for (var i = 0; i < banks.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: ChoiceChip(
                        label: Text(
                          banks[i].name,
                          style: opusText(th, size: 12),
                        ),
                        selected: i == idx,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        selectedColor: th.accent.withValues(alpha: 0.25),
                        backgroundColor: th.buttonBg,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        onSelected: (_) =>
                            app.updateConfig((c) => c.activeBank = i),
                      ),
                    ),
                  const Spacer(),
                  AdwIconButton(
                    theme: th,
                    icon: Icons.tune_rounded,
                    size: 26,
                    iconSize: 16,
                    tooltip: t('editButtons'),
                    onTap: () => exec.run(context, 'editbuttons'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          ButtonBankView(
            theme: th,
            bank: banks[idx],
            height: 32,
            onPress: (_, b, secondary) =>
                exec.runButton(context, b, secondary: secondary),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ Statusleiste

  Widget _statusBar() {
    final s = cur.stats;
    final selText = s.selDirs + s.selFiles > 0
        ? t('selInfo', {
            'n': s.selDirs + s.selFiles,
            'size': Fs.fmtSize(s.selBytes),
          })
        : t('itemsInfo', {'n': s.dirs + s.files, 'size': Fs.fmtSize(s.bytes)});
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: th.panel,
        border: Border(top: BorderSide(color: th.light)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: th.listFg.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 6),
          Text(
            selText,
            style: opusText(
              th,
              size: 12,
              color: th.listFg.withValues(alpha: 0.7),
            ),
          ),
          if (app.clipboard != null) ...[
            const SizedBox(width: 12),
            Chip2(
              t(app.clipboard!.cut ? 'clipCut' : 'clipCopy', {
                'n': app.clipboard!.paths.length,
              }),
              theme: th,
            ),
          ],
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              app.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: opusText(
                th,
                size: 12,
                color: th.listFg.withValues(alpha: 0.7),
              ),
            ),
          ),
          if (app.progress != null) ...[
            SizedBox(
              width: 160,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: app.progress == 0 ? null : app.progress,
                  minHeight: 5,
                  color: th.accent,
                  backgroundColor: th.buttonBg,
                ),
              ),
            ),
            AdwIconButton(
              theme: th,
              icon: Icons.close_rounded,
              size: 22,
              iconSize: 14,
              tooltip: t('abort'),
              onTap: () => app.cancelRequested = true,
            ),
          ],
          FutureBuilder<(int, int)?>(
            future: _usage(cur.path),
            builder: (context, snap) {
              final u = snap.data;
              if (u == null) return const SizedBox();
              return Row(
                children: [
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 70,
                    child: UsageBar(
                      theme: th,
                      value: 1 - u.$2 / u.$1,
                      height: 5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t('freeShort', {'free': Fs.fmtSize(u.$2)}),
                    style: opusText(
                      th,
                      size: 12,
                      color: th.listFg.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  final Map<String, Future<(int, int)?>> _usageCache = {};
  Future<(int, int)?> _usage(String path) {
    if (Vfs.isVirtual(path)) return Future.value(null);
    if (_usageCache.length > 50) _usageCache.clear();
    return _usageCache[path] ??= SystemService.diskUsage(path);
  }

  // ------------------------------------------------------------------ Mobil

  Widget _mobile(BoxConstraints c) {
    final sel = cur.selection;
    return Scaffold(
      key: _scaffold,
      backgroundColor: th.background,
      drawer: Drawer(
        backgroundColor: th.panel,
        width: 300,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Image.asset('assets/icon/icon_256.png', width: 32),
                    const SizedBox(width: 10),
                    Text(
                      'VerzeichnisOpus',
                      style: opusText(th, size: 17, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Sidebar(
                  app: app,
                  actions: actions,
                  onNavigate: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              color: th.background,
              child: Row(
                children: [
                  AdwIconButton(
                    theme: th,
                    icon: Icons.menu_rounded,
                    size: 44,
                    iconSize: 22,
                    onTap: () => _scaffold.currentState?.openDrawer(),
                  ),
                  Expanded(child: _searchOpen ? _searchField() : _pathBar(cur)),
                  AdwIconButton(
                    theme: th,
                    icon: _searchOpen
                        ? Icons.close_rounded
                        : Icons.search_rounded,
                    size: 44,
                    iconSize: 22,
                    onTap: _toggleSearch,
                  ),
                  Builder(
                    builder: (bctx) => AdwIconButton(
                      theme: th,
                      icon: Icons.more_vert_rounded,
                      size: 44,
                      iconSize: 22,
                      onTap: () {
                        final box = bctx.findRenderObject() as RenderBox;
                        _mainMenu(
                          box.localToGlobal(Offset(0, box.size.height)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            _tabStrip(app.source),
            Expanded(
              child: FileView(
                key: ValueKey(cur),
                app: app,
                lister: cur,
                pane: app.source,
                actions: actions,
              ),
            ),
            if (app.progress != null)
              LinearProgressIndicator(
                value: app.progress,
                minHeight: 3,
                color: th.accent,
              ),
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: th.panel,
                border: Border(top: BorderSide(color: th.light)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: sel.isEmpty
                    ? [
                        _mBtn(
                          Icons.arrow_upward_rounded,
                          t('parent'),
                          cur.parent,
                        ),
                        _mBtn(
                          Icons.create_new_folder_rounded,
                          t('newFolder'),
                          () => actions.newFolder(context),
                        ),
                        _mBtn(
                          Icons.content_paste_rounded,
                          t('paste'),
                          app.clipboard == null
                              ? null
                              : () => actions.paste(context),
                        ),
                        _mBtn(
                          cur.grid
                              ? Icons.view_list_rounded
                              : Icons.grid_view_rounded,
                          t('view'),
                          () => _setGrid(!cur.grid),
                        ),
                      ]
                    : [
                        _mBtn(
                          Icons.content_copy_rounded,
                          t('copy'),
                          () => actions.copy(),
                        ),
                        _mBtn(
                          Icons.content_cut_rounded,
                          t('cut'),
                          () => actions.copy(cut: true),
                        ),
                        _mBtn(
                          Icons.drive_file_rename_outline_rounded,
                          t('rename'),
                          () => actions.rename(context),
                        ),
                        _mBtn(
                          Icons.delete_rounded,
                          t('delete'),
                          () => actions.trash(context),
                        ),
                        _mBtn(
                          Icons.close_rounded,
                          t('nSelected', {'n': sel.length}),
                          cur.selectNone,
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mBtn(IconData icon, String label, VoidCallback? onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 22,
            color: th.listFg.withValues(alpha: onTap == null ? 0.3 : 0.85),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: opusText(
              th,
              size: 11,
              color: th.listFg.withValues(alpha: onTap == null ? 0.3 : 0.75),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Crumb extends StatefulWidget {
  const _Crumb({
    required this.theme,
    required this.label,
    required this.last,
    required this.onTap,
    this.onDrop,
  });
  final OpusTheme theme;
  final String label;
  final bool last;
  final VoidCallback onTap;
  final void Function(List<String>)? onDrop;

  @override
  State<_Crumb> createState() => _CrumbState();
}

class _CrumbState extends State<_Crumb> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    Widget w(bool drop) => MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: drop
                ? th.accent.withValues(alpha: 0.25)
                : _hover
                ? th.listFg.withValues(alpha: 0.07)
                : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            widget.label,
            style: opusText(
              th,
              size: 13.5,
              weight: widget.last ? FontWeight.w700 : FontWeight.w500,
              color: th.listFg.withValues(alpha: widget.last ? 1 : 0.7),
            ),
          ),
        ),
      ),
    );
    if (widget.onDrop == null) return w(false);
    return DragTarget<List<String>>(
      onAcceptWithDetails: (d) => widget.onDrop!(d.data),
      builder: (_, cand, _) => w(cand.isNotEmpty),
    );
  }
}

class _TabChip extends StatefulWidget {
  const _TabChip({
    required this.theme,
    required this.lister,
    required this.selected,
    required this.activePane,
    required this.canClose,
    required this.icon,
    required this.onTap,
    required this.onClose,
    required this.onDrop,
  });
  final OpusTheme theme;
  final ListerState lister;
  final bool selected;
  final bool activePane;
  final bool canClose;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final void Function(List<String>) onDrop;

  @override
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    return ListenableBuilder(
      listenable: widget.lister,
      builder: (context, _) => DragTarget<List<String>>(
        onWillAcceptWithDetails: (_) {
          // Beim Darüberziehen Tab aktivieren (wie im Browser)
          if (!widget.selected) widget.onTap();
          return !widget.lister.isVirtual ||
              RemoteFs.isRemote(widget.lister.path);
        },
        onAcceptWithDetails: (d) => widget.onDrop(d.data),
        builder: (_, cand, _) => MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Listener(
            onPointerDown: (e) {
              if (e.buttons == kMiddleMouseButton && widget.canClose) {
                widget.onClose();
              }
            },
            child: GestureDetector(
              onTap: widget.onTap,
              child: Container(
                width: 200,
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.only(left: 10, right: 4),
                decoration: BoxDecoration(
                  color: widget.selected
                      ? th.listBg
                      : _hover
                      ? th.listFg.withValues(alpha: 0.05)
                      : th.listFg.withValues(alpha: 0.025),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                  border: widget.selected
                      ? Border(
                          top: BorderSide(
                            color: widget.activePane ? th.accent : th.light,
                            width: 2,
                          ),
                          left: BorderSide(color: th.light),
                          right: BorderSide(color: th.light),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.icon,
                      size: 15,
                      color: widget.selected
                          ? th.accent
                          : th.listFg.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        widget.lister.isSearch
                            ? '🔍 ${widget.lister.searchQuery}'
                            : Vfs.title(widget.lister.path, t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: opusText(
                          th,
                          size: 13,
                          weight: widget.selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: th.listFg.withValues(
                            alpha: widget.selected ? 1 : 0.7,
                          ),
                        ),
                      ),
                    ),
                    if (widget.lister.loading)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 1.6),
                      )
                    else if (widget.canClose && (_hover || widget.selected))
                      AdwIconButton(
                        theme: th,
                        icon: Icons.close_rounded,
                        size: 22,
                        iconSize: 14,
                        onTap: widget.onClose,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.theme,
    required this.icon,
    required this.tooltip,
    this.label,
    this.onTap,
    this.color,
  });
  final OpusTheme theme;
  final IconData icon;
  final String tooltip;
  final String? label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final th = theme;
    final fg = (color ?? th.listFg).withValues(
      alpha: onTap == null ? 0.3 : 0.85,
    );
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        hoverColor: th.listFg.withValues(alpha: 0.07),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: label == null ? 8 : 10,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: opusText(
                    th,
                    size: 13,
                    color: fg,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
