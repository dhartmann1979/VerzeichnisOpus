/// Hauptfenster: zwei Listen, Mittelleiste, Buttonbank und Statuszeile.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/themes.dart';
import '../services/executor.dart';
import '../state/app_state.dart';
import 'button_bank.dart';
import 'effects.dart';
import 'lister_view.dart';
import 'modern/widgets.dart';
import 'platform_channel.dart';
import 'night_icon.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.app, this.startAction});
  final AppState app;
  final String? startAction;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Executor exec = Executor(widget.app);
  final FocusNode _focus = FocusNode();

  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (Platform.isAndroid) {
        await ensureAndroidStoragePermission(context, app);
      }
      if (widget.startAction != null && mounted) {
        exec.run(context, widget.startAction!);
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Map<ShortcutActivator, VoidCallback> get _shortcuts {
    void r(String c) => exec.run(context, c);
    return {
      const SingleActivator(LogicalKeyboardKey.keyA, control: true): () =>
          r('all'),
      const SingleActivator(LogicalKeyboardKey.keyA, meta: true): () =>
          r('all'),
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          app.progress != null ? app.cancelRequested = true : r('none'),
      const SingleActivator(LogicalKeyboardKey.delete): () => r('delete'),
      const SingleActivator(LogicalKeyboardKey.f2): () => r('rename'),
      const SingleActivator(LogicalKeyboardKey.f3): () => r('read'),
      const SingleActivator(LogicalKeyboardKey.f4): () => r('show'),
      const SingleActivator(LogicalKeyboardKey.f5): () => r('copy'),
      const SingleActivator(LogicalKeyboardKey.f6): () => r('move'),
      const SingleActivator(LogicalKeyboardKey.f7): () => r('makedir'),
      const SingleActivator(LogicalKeyboardKey.f8): () => r('delete'),
      const SingleActivator(LogicalKeyboardKey.f9): () => r('settings'),
      const SingleActivator(LogicalKeyboardKey.backspace): () => r('parent'),
      const SingleActivator(LogicalKeyboardKey.tab): () =>
          app.setSource(1 - app.source),
      const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
          r('refresh'),
      const SingleActivator(LogicalKeyboardKey.keyH, control: true): () =>
          r('hidden'),
      const SingleActivator(LogicalKeyboardKey.keyT, control: true): () =>
          r('theme'),
      const SingleActivator(LogicalKeyboardKey.keyB, control: true): () =>
          r('bank'),
      const SingleActivator(LogicalKeyboardKey.keyI, control: true): () =>
          r('info'),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final th = app.theme;
        return CallbackShortcuts(
          bindings: _shortcuts,
          child: Focus(
            focusNode: _focus,
            autofocus: true,
            child: Scaffold(
              backgroundColor: th.background,
              body: NightBackground(
                theme: th,
                child: Stack(
                  children: [
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, c) =>
                            c.maxWidth < 760 ? _mobile(th) : _desktop(th),
                      ),
                    ),
                    if (app.config.crtEffect)
                      Positioned.fill(
                        child: CrtOverlay(intensity: app.config.crtIntensity),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _lister(int i) => ListerView(
    key: ValueKey('lister$i'),
    app: app,
    index: i,
    onActivate: (l, e) => exec.openEntry(context, l, e),
    onDrop: (target, paths, move) {
      app.setSource(1 - target);
      exec.transferPaths(context, paths, app.listers[target].path, move: move);
    },
  );

  Widget _desktop(NightTheme th) {
    final s = app.config.uiScale;
    return Column(
      children: [
        _titleBar(th, compact: false),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _lister(0)),
              _centerStrip(th, s),
              Expanded(child: _lister(1)),
            ],
          ),
        ),
        _bankArea(th, s, mobile: false),
        _statusBar(th, s),
      ],
    );
  }

  Widget _mobile(NightTheme th) {
    final s = app.config.uiScale;
    final tab = app.source;
    return Column(
      children: [
        _titleBar(th, compact: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (final i in [0, 1])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: NightButton(
                      theme: th,
                      label:
                          '${i == 0 ? 'A' : 'B'} · ${app.listers[i].path.split(Platform.pathSeparator).last}',
                      icon: i == tab
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      bg: i == tab ? th.srcColor : null,
                      fg: i == tab
                          ? (th.srcColor.computeLuminance() > 0.45
                                ? Colors.black
                                : Colors.white)
                          : null,
                      height: 34 * s,
                      onTap: () => app.setSource(i),
                    ),
                  ),
                ),
              SizedBox(
                width: 44,
                child: NightButton(
                  theme: th,
                  label: '',
                  icon: Icons.swap_horiz,
                  height: 34 * s,
                  onTap: () => exec.run(context, 'swap'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(index: tab, children: [_lister(0), _lister(1)]),
        ),
        _bankArea(th, s, mobile: true),
        _statusBar(th, s),
      ],
    );
  }

  Widget _titleBar(NightTheme th, {required bool compact}) {
    final s = app.config.uiScale;
    Widget icon(IconData i, String cmd, String tip) => Padding(
      padding: const EdgeInsets.only(left: 3),
      child: SizedBox(
        width: 34 * s,
        child: NightButton(
          theme: th,
          label: '',
          icon: i,
          tooltip: tip,
          height: 26 * s,
          onTap: () => exec.run(context, cmd),
        ),
      ),
    );
    return windowDrag(
      Container(
        margin: const EdgeInsets.fromLTRB(3, 3, 3, 0),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: nightFrame(th, fill: th.panel),
        child: Row(
          children: [
            ShaderMask(
              shaderCallback: (r) =>
                  LinearGradient(colors: [th.accent, th.srcColor, th.destColor])
                      .createShader(r),
              child: Text(
                'Dateinacht',
                style: nightText(
                  th,
                  size: (compact ? 18 : 20) * s,
                  color: Colors.white,
                  weight: FontWeight.w800,
                ),
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 10),
              Text(
                'v$appVersion',
                style: nightText(
                  th,
                  size: 11 * s,
                  color: th.listFg.withValues(alpha: 0.6),
                ),
              ),
            ],
            const Spacer(),
            icon(Icons.storage, 'drives', t('drivesTitle')),
            icon(Icons.palette_outlined, 'theme', t('theme')),
            icon(Icons.grid_view, 'editbuttons', t('editButtons')),
            icon(Icons.settings, 'settings', t('settings')),
            if (!compact) icon(Icons.info_outline, 'about', t('about')),
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: SizedBox(
                width: 34 * s,
                child: NightButton(
                  theme: th,
                  label: '',
                  icon: Icons.auto_awesome_mosaic,
                  tooltip: t('modernLayout'),
                  height: 26 * s,
                  onTap: () => app.updateConfig((c) => c.layout = 'modern'),
                ),
              ),
            ),
            WindowButtons(theme: th, layout: app.look.buttonLayout),
          ],
        ),
      ),
    );
  }

  Widget _centerStrip(NightTheme th, double s) {
    Widget b(String label, String cmd, String tip, {IconData? icon}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: NightButton(
        theme: th,
        label: label,
        icon: icon,
        tooltip: tip,
        height: 26 * s,
        dense: true,
        onTap: () => exec.run(context, cmd),
      ),
    );
    return SizedBox(
      width: 40 * s,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          children: [
            const SizedBox(height: 30),
            b(
              '',
              'copy',
              'Kopieren / Copy (F5)',
              icon: app.source == 0 ? Icons.arrow_forward : Icons.arrow_back,
            ),
            b(
              '',
              'move',
              'Verschieben / Move (F6)',
              icon: app.source == 0
                  ? Icons.double_arrow
                  : Icons.keyboard_double_arrow_left,
            ),
            const SizedBox(height: 8),
            b('', 'swap', 'Tauschen / Swap', icon: Icons.swap_horiz),
            b('=', 'mirror', 'Spiegeln / Mirror'),
            b('', 'parent', 'Eltern / Parent', icon: Icons.arrow_upward),
            b('/', 'root', 'Wurzel / Root'),
            b('~', 'home', 'Home'),
            b('', 'refresh', 'Neu lesen / Rescan', icon: Icons.refresh),
            const SizedBox(height: 8),
            b('A', 'all', 'Alle / All'),
            b('N', 'none', 'Keine / None'),
            b('T', 'toggle', 'Umkehren / Toggle'),
            const Spacer(),
            b(
              '',
              'hidden',
              'Versteckte / Hidden',
              icon: app.config.showHidden
                  ? Icons.visibility
                  : Icons.visibility_off,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bankArea(NightTheme th, double s, {required bool mobile}) {
    final banks = app.config.banks;
    if (banks.isEmpty) return const SizedBox();
    final idx = app.config.activeBank.clamp(0, banks.length - 1);
    final bank = banks[idx];
    final height = app.config.buttonHeight * s * (mobile ? 1.3 : 1);
    Widget view = ButtonBankView(
      theme: th,
      bank: bank,
      height: height,
      scale: s,
      columnsOverride: mobile ? (bank.columns > 4 ? 4 : bank.columns) : null,
      onPress: (_, b, sec) => exec.runButton(context, b, secondary: sec),
    );
    if (mobile) {
      view = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: (height + 3) * 3),
        child: SingleChildScrollView(child: view),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.all(3),
      decoration: nightFrame(th, fill: th.panel),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (banks.length > 1)
            SizedBox(
              height: 22 * s,
              child: Row(
                children: [
                  for (var i = 0; i < banks.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 3, bottom: 2),
                      child: GestureDetector(
                        onTap: () => app.updateConfig((c) => c.activeBank = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == idx ? th.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(th.radius / 2),
                            border: Border.all(
                              color: th.accent.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            banks[i].name,
                            style: nightText(
                              th,
                              size: 11 * s,
                              color: i == idx
                                  ? (th.accent.computeLuminance() > 0.45
                                        ? Colors.black
                                        : Colors.white)
                                  : th.listFg,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          view,
        ],
      ),
    );
  }

  Widget _statusBar(NightTheme th, double s) {
    return Container(
      margin: const EdgeInsets.all(3),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 24 * s,
      decoration: nightFrame(th, fill: th.listBg, recessed: true),
      child: Row(
        children: [
          Expanded(
            child: Text(
              app.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: nightText(th, size: 12 * s, color: th.listFg),
            ),
          ),
          if (app.progress != null) ...[
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                value: app.progress,
                color: th.accent,
                backgroundColor: th.accent.withValues(alpha: 0.2),
                minHeight: 8,
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () => app.cancelRequested = true,
              child: NightIcon(Icons.cancel, size: 16, color: th.destColor),
            ),
          ],
        ],
      ),
    );
  }
}
