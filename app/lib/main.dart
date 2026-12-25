/// Dateinacht – der Dateimanager für alle Systeme.
library;

import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'i18n.dart';
import 'models/config.dart';
import 'services/cloud.dart';
import 'services/system.dart';
import 'services/update.dart';
import 'ui/modern/shell.dart';
import 'ui/night_icon.dart';
import 'state/app_state.dart';
import 'ui/button_editor.dart';
import 'ui/home.dart';
import 'ui/settings_page.dart';

// Kommandozeile (Desktop):
//   --left <pfad> --right <pfad>   Startpfade
//   --theme <id> --lang de|en      Theme und Sprache
//   --config-dir <pfad>            eigenes Konfigurationsverzeichnis (portabel)
//   --select <muster>              Muster in der Quelle auswählen
//   --open settings|buttons|templates|network|connect|cloud|<befehl>
//   --layout modern|classic --appearance tafkardarso|system|light|dark --accent #rrggbb
//   --tab <pfad> (mehrfach), --dual, --grid
//   <pfad> oder file:///…       Ordner öffnen (z. B. von xdg-open)
//   --set-default / --unset-default   Standard-Dateimanager setzen/zurücksetzen
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  String? arg(String name) {
    final i = args.indexOf('--$name');
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  // Nur Systemintegration, ohne Fenster (für Installer und Terminal)
  if (args.contains('--set-default') || args.contains('--unset-default')) {
    final set = args.contains('--set-default');
    final r = set
        ? await SystemService.makeDefaultFileManager()
        : await SystemService.resetDefaultFileManager();
    stdout.writeln(
      set
          ? (r == 'ok'
                ? 'Dateinacht ist jetzt Standard-Dateimanager.'
                : 'Fehlgeschlagen: $r')
          : 'Standard-Dateimanager zurückgesetzt: $r',
    );
    exit(r == 'ok' || !set ? 0 : 1);
  }
  ConfigStore.overrideDir = arg('config-dir');
  final config = await ConfigStore.load();
  if (arg('theme') != null) config.themeId = arg('theme')!;
  if (arg('lang') != null) config.language = arg('lang')!;
  if (args.contains('--crt')) config.crtEffect = true;
  if (arg('layout') != null) config.layout = arg('layout')!;
  if (arg('appearance') != null) config.appearance = arg('appearance')!;
  if (arg('accent') != null) config.accent = arg('accent')!;
  if (args.contains('--dual')) config.dualPane = true;
  if (args.contains('--grid')) config.gridView = true;
  if (args.contains('--toolbar-off')) config.showToolbar = false;
  if (args.contains('--buttons')) config.showButtonBank = true;
  // Positionsargument: Ordner, der geöffnet werden soll
  String? positional;
  const withValue = {
    '--left',
    '--right',
    '--theme',
    '--lang',
    '--config-dir',
    '--select',
    '--open',
    '--layout',
    '--appearance',
    '--accent',
    '--tab',
  };
  for (var i = 0; i < args.length; i++) {
    if (withValue.contains(args[i])) {
      i++;
      continue;
    }
    if (!args[i].startsWith('--')) {
      positional = SystemService.pathFromArg(args[i]);
    }
  }
  final app = AppState(config);
  await CloudService.instance.load();
  unawaited(
    SystemService.ensureDesktopIntegration().then(
      (_) => SystemService.migrateLegacyDesktop(),
    ),
  );
  unawaited(SystemService.loadTemplates());
  await app.init(left: positional ?? arg('left'), right: arg('right'));
  UpdateService.instance.onReady = (i) =>
      app.say(t('updateReadySay', {'v': i.version}));
  UpdateService.instance.start(enabled: config.autoUpdate);
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == '--tab') {
      await app.newTab(args[i + 1], pane: 0, activate: true);
    }
  }
  if (arg('select') != null) app.src.selectPattern(arg('select')!);
  final search = arg('search');
  runApp(
    DateinachtApp(
      app: app,
      open: search != null ? 'search:$search' : arg('open'),
    ),
  );
}

class DateinachtApp extends StatelessWidget {
  const DateinachtApp({super.key, required this.app, this.open});
  final AppState app;
  final String? open;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final th = app.theme;
        Widget home = app.config.modern
            ? ModernHome(app: app, startAction: _startAction)
            : HomePage(app: app, startAction: _startAction);
        if (open == 'settings') {
          home = _Stacked(
            base: home,
            top: SettingsPage(app: app),
          );
        }
        if (open == 'buttons') {
          home = _Stacked(
            base: home,
            top: ButtonEditorPage(app: app),
          );
        }
        if (open == 'templates') {
          home = _Stacked(
            base: home,
            top: ButtonEditorPage(app: app, initialTemplates: true),
          );
        }
        return MaterialApp(
          title: 'Dateinacht',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: th.dark ? Brightness.dark : Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: th.accent,
              brightness: th.dark ? Brightness.dark : Brightness.light,
            ),
            extensions: [EdgyStyle(th.edgy)],
            fontFamily: th.font,
            fontFamilyFallback: const [
              'Inter',
              'Noto Sans',
              'Segoe UI',
              'Noto Color Emoji',
            ],
            scaffoldBackgroundColor: th.background,
            dividerColor: th.light,
            scrollbarTheme: ScrollbarThemeData(
              thumbColor: WidgetStatePropertyAll(
                th.listFg.withValues(alpha: 0.25),
              ),
              radius: const Radius.circular(8),
              thickness: const WidgetStatePropertyAll(7),
            ),
            tooltipTheme: TooltipThemeData(
              decoration: BoxDecoration(
                color: th.panel.withValues(alpha: 1),
                border: Border.all(color: th.accent),
              ),
              textStyle: TextStyle(
                fontFamily: th.font,
                color: th.listFg,
                fontSize: 13 * th.fontScale,
              ),
            ),
          ),
          home: home,
        );
      },
    );
  }

  String? get _startAction =>
      open == null || const {'settings', 'buttons', 'templates'}.contains(open)
      ? null
      : open;
}

/// Öffnet eine Unterseite direkt beim Start (für Screenshots und Verknüpfungen).
class _Stacked extends StatelessWidget {
  const _Stacked({required this.base, required this.top});
  final Widget base;
  final Widget top;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateInitialRoutes: (_, _) => [
      MaterialPageRoute(builder: (_) => base),
      MaterialPageRoute(builder: (_) => top),
    ],
  );
}
