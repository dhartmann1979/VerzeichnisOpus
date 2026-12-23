/// Führt die Befehle der QuickButtons und Tastenkürzel aus.
library;

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../i18n.dart';
import '../models/buttons.dart';
import '../models/commands.dart';
import '../models/themes.dart';
import '../state/app_state.dart';
import '../state/lister.dart';
import '../ui/button_editor.dart';
import '../ui/dialogs.dart';
import '../ui/effects.dart';
import '../ui/settings_page.dart';
import '../ui/viewers.dart';
import 'fs.dart';

class Executor {
  Executor(this.app);
  final AppState app;
  bool _running = false;

  OpusTheme get th => app.theme;

  Future<void> runButton(
    BuildContext context,
    ButtonDef b, {
    bool secondary = false,
  }) async {
    final cmd = secondary ? b.rightCommand : b.command;
    final arg = secondary ? b.rightArg : b.arg;
    if (cmd.isEmpty) return;
    await run(context, cmd, arg);
  }

  Future<void> run(BuildContext context, String cmd, [String arg = '']) async {
    if (_running && !const {'all', 'none', 'toggle', 'refresh'}.contains(cmd)) {
      app.say(t('busy'));
      return;
    }
    _running = true;
    try {
      await _dispatch(context, cmd, arg);
    } on OpCancelled {
      app.setProgress(null, t('abort'));
    } catch (e) {
      app.setProgress(
        null,
        t('error', {
          'e': e is FileSystemException ? '${e.message} ${e.path ?? ''}' : e,
        }),
      );
    } finally {
      _running = false;
      if (app.progress != null) app.setProgress(null);
    }
  }

  Future<void> _dispatch(BuildContext context, String cmd, String arg) async {
    final src = app.src, dst = app.dst;
    final info = Commands.byId[cmd];
    if (info != null &&
        info.desktopOnly &&
        (Platform.isAndroid || Platform.isIOS) &&
        cmd != 'run') {
      app.say(t('desktopOnly'));
      return;
    }
    switch (cmd) {
      case 'copy':
        await _transfer(context, move: false);
      case 'move':
        await _transfer(context, move: true);
      case 'copyas':
        await _transfer(context, move: false, ask: true);
      case 'delete':
        await _delete(context);
      case 'rename':
        await _rename(context);
      case 'makedir':
        final name = await askText(
          context,
          th,
          t('makedirTitle'),
          label: t('name'),
        );
        if (name != null && name.trim().isNotEmpty) {
          await Directory(p.join(src.path, name.trim())).create();
          await src.refresh();
          src.selected.add(p.join(src.path, name.trim()));
          app.say('${t('makedirTitle')}: ${name.trim()}');
        }
      case 'newfile':
        final name = await askText(
          context,
          th,
          t('newfileTitle'),
          label: t('name'),
          initial: 'Neu.txt',
          selectBase: true,
        );
        if (name != null && name.trim().isNotEmpty) {
          final f = File(p.join(src.path, name.trim()));
          if (!await f.exists()) await f.create();
          await src.refresh();
        }
      case 'duplicate':
        final sel = _needSelection();
        if (sel == null) return;
        var n = 0;
        for (final e in sel) {
          final name = Fs.uniqueName(
            src.path,
            e.name,
            lang == 'de' ? 'Kopie' : 'copy',
          );
          await Fs.transfer(
            sources: [e.path],
            destDir: src.path,
            move: false,
            rename: (_) => name,
            askOverwrite: false,
            onConflict: (_) async => ConflictChoice.skip,
            onProgress: (_, _, _) {},
            cancelled: () => false,
          );
          n++;
        }
        await src.refresh();
        app.say(t('copied', {'n': n}));
      case 'all':
        src.selectAll();
      case 'none':
        src.selectNone();
      case 'toggle':
        src.invert();
      case 'pattern':
        final pat = arg.isNotEmpty
            ? arg
            : await askText(
                context,
                th,
                t('patternTitle'),
                initial: '*',
                label: t('pattern'),
              );
        if (pat != null && pat.isNotEmpty) {
          app.say('${src.selectPattern(pat)} × $pat');
        }
      case 'filter':
        final pat = arg.isNotEmpty
            ? arg
            : await askText(
                context,
                th,
                t('filterTitle'),
                initial: src.filter,
                label: t('pattern'),
              );
        if (pat != null) src.setFilter(pat.trim());
      case 'parent':
        await src.parent();
      case 'root':
        await src.open(Fs.root(src.path));
      case 'home':
        await src.open(await Fs.defaultStart());
      case 'goto':
        final path = arg.isNotEmpty
            ? arg
            : await askText(context, th, t('gotoPath'), initial: src.path);
        if (path != null && path.isNotEmpty) await src.open(path);
      case 'drives':
        if (context.mounted) await _drives(context);
      case 'refresh':
        await app.refreshAll();
        app.say(t('ready'));
      case 'swap':
        final a = src.path, b = dst.path;
        await src.open(b);
        await dst.open(a);
      case 'mirror':
        await dst.open(src.path);
      case 'compare':
        await _compare();
      case 'dirsize':
        await _dirSize();
      case 'info':
        if (context.mounted) await _info(context);
      case 'read':
        await _view(context, hex: false);
      case 'hexread':
        await _view(context, hex: true);
      case 'show':
        await _show(context);
      case 'run':
        await _runExternal();
      case 'shell':
        if (context.mounted) await _shell(context, arg);
      case 'hidden':
        app.updateConfig((c) => c.showHidden = !c.showHidden);
        app.say(app.config.showHidden ? t('hiddenOn') : t('hiddenOff'));
      case 'theme':
        final ids = Themes.all.map((e) => e.id).toList();
        final next = arg.isNotEmpty && ids.contains(arg)
            ? arg
            : ids[(ids.indexOf(app.config.themeId) + 1) % ids.length];
        app.updateConfig((c) => c.themeId = next);
        app.say(t('themeSwitched', {'name': Themes.byId(next).name}));
      case 'bank':
        final banks = app.config.banks;
        if (banks.isEmpty) return;
        var i = int.tryParse(arg);
        i = i != null
            ? i - 1
            : banks.indexWhere(
                (b) => b.name.toLowerCase() == arg.toLowerCase(),
              );
        if (i < 0 || i >= banks.length) {
          i = (app.config.activeBank + 1) % banks.length;
        }
        app.updateConfig((c) => c.activeBank = i!);
        app.say(t('bankSwitched', {'name': banks[i].name}));
      case 'settings':
        if (context.mounted) {
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => SettingsPage(app: app)));
        }
      case 'editbuttons':
        if (context.mounted) {
          await Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => ButtonEditorPage(app: app)));
        }
      case 'about':
        if (context.mounted) await showAbout(context, th);
      case 'nop':
        break;
      default:
        app.say('? $cmd');
    }
  }

  List<Entry>? _needSelection() {
    final sel = app.src.selection;
    if (sel.isEmpty) {
      app.say(t('nothingSelected'));
      return null;
    }
    return sel;
  }

  Future<void> transferPaths(
    BuildContext context,
    List<String> paths,
    String destDir, {
    required bool move,
  }) async {
    if (_running) return;
    _running = true;
    try {
      await _doTransfer(context, paths, destDir, move: move);
    } on OpCancelled {
      app.setProgress(null, t('abort'));
    } catch (e) {
      app.setProgress(null, t('error', {'e': e}));
    } finally {
      _running = false;
    }
  }

  Future<void> _transfer(
    BuildContext context, {
    required bool move,
    bool ask = false,
  }) async {
    final sel = _needSelection();
    if (sel == null) return;
    if (p.equals(app.src.path, app.dst.path) && !ask) {
      app.say(t('sameDir'));
      return;
    }
    if (ask) {
      for (final e in sel) {
        if (!context.mounted) return;
        final name = await askText(
          context,
          th,
          '${t('copying')}: ${e.name}',
          initial: e.name,
          label: t('newName'),
          selectBase: true,
        );
        if (name == null) return;
        await Fs.transfer(
          sources: [e.path],
          destDir: app.dst.path,
          move: false,
          rename: (_) => name,
          askOverwrite: app.config.confirmOverwrite,
          onConflict: (n) => _conflict(context, n),
          onProgress: (_, _, _) {},
          cancelled: () => false,
        );
      }
      await app.refreshAll();
      return;
    }
    await _doTransfer(
      context,
      sel.map((e) => e.path).toList(),
      app.dst.path,
      move: move,
    );
  }

  Future<void> _doTransfer(
    BuildContext context,
    List<String> paths,
    String destDir, {
    required bool move,
  }) async {
    app.cancelRequested = false;
    final verb = move ? t('moving') : t('copying');
    app.setProgress(0, '$verb …');
    final n = await Fs.transfer(
      sources: paths,
      destDir: destDir,
      move: move,
      askOverwrite: app.config.confirmOverwrite,
      onConflict: (name) => _conflict(context, name),
      onProgress: (cur, done, total) => app.setProgress(
        total == 0 ? 1 : done / total,
        cur.isEmpty ? null : '$verb ${p.basename(cur)}',
      ),
      cancelled: () => app.cancelRequested,
    );
    app.setProgress(null, move ? t('moved', {'n': n}) : t('copied', {'n': n}));
    await app.refreshAll();
  }

  Future<ConflictChoice> _conflict(BuildContext context, String name) async {
    if (!context.mounted) return ConflictChoice.abort;
    final r = await choose<ConflictChoice>(
      context,
      th,
      t('replace'),
      t('exists', {'name': name}),
      [
        (t('replace'), ConflictChoice.replace),
        (t('replaceAll'), ConflictChoice.replaceAll),
        (t('skip'), ConflictChoice.skip),
        (t('skipAll'), ConflictChoice.skipAll),
        (t('abort'), ConflictChoice.abort),
      ],
    );
    return r ?? ConflictChoice.abort;
  }

  Future<void> _delete(BuildContext context) async {
    final sel = _needSelection();
    if (sel == null) return;
    if (app.config.confirmDelete) {
      final list =
          sel
              .take(12)
              .map((e) => '• ${e.name}${e.isDir ? '/' : ''}')
              .join('\n') +
          (sel.length > 12 ? '\n…' : '');
      if (!context.mounted ||
          !await confirm(
            context,
            th,
            t('delete'),
            t('confirmDelete', {'n': sel.length, 'list': list}),
          )) {
        return;
      }
    }
    app.cancelRequested = false;
    final n = await Fs.delete(
      sel.map((e) => e.path).toList(),
      (cur, done, total) =>
          app.setProgress(done / total, '${t('deleting')} ${p.basename(cur)}'),
      () => app.cancelRequested,
    );
    app.setProgress(null, t('deleted', {'n': n}));
    await app.refreshAll();
  }

  Future<void> _rename(BuildContext context) async {
    final sel = _needSelection();
    if (sel == null) return;
    for (final e in sel) {
      if (!context.mounted) return;
      final name = await askText(
        context,
        th,
        t('renameTitle'),
        initial: e.name,
        label: t('newName'),
        selectBase: true,
      );
      if (name == null) return;
      if (name.trim().isEmpty || name == e.name) continue;
      final target = p.join(p.dirname(e.path), name.trim());
      if (e.isDir) {
        await Directory(e.path).rename(target);
      } else {
        await File(e.path).rename(target);
      }
    }
    await app.refreshAll();
  }

  Future<void> _compare() async {
    final src = app.src;
    final other = {for (final e in app.dst.entries) e.name: e};
    src.selected.clear();
    var n = 0;
    for (final e in src.entries) {
      final o = other[e.name];
      if (o == null ||
          (!e.isDir &&
              (e.modified.isAfter(o.modified.add(const Duration(seconds: 2))) ||
                  e.size != o.size))) {
        src.selected.add(e.path);
        n++;
      }
    }
    src.reapply();
    app.say(t('compareResult', {'n': n}));
  }

  Future<void> _dirSize() async {
    final src = app.src;
    final dirs = src.selection.where((e) => e.isDir).toList();
    final targets = dirs.isEmpty
        ? src.entries.where((e) => e.isDir).toList()
        : dirs;
    app.say(t('calc'));
    for (final e in targets) {
      final (bytes, files) = await Fs.dirSize(e.path);
      e.dirSize = bytes;
      app.say(
        t('sizeResult', {
          'name': e.name,
          'size': Fs.fmtSize(bytes),
          'files': files,
        }),
      );
      src.reapply();
    }
  }

  Future<void> _info(BuildContext context) async {
    final sel = _needSelection();
    if (sel == null) return;
    final rows = <Widget>[];
    for (final e in sel.take(20)) {
      final size = e.isDir ? (await Fs.dirSize(e.path)).$1 : e.size;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            '${e.name}\n'
            '  ${t('type')}: ${e.isDir ? t('directory') : t('file')}${e.isLink ? ' (${t('link')})' : ''}\n'
            '  ${t('size')}: ${Fs.fmtSize(size)} ($size ${t('bytes')})\n'
            '  ${t('modified')}: ${Fs.fmtDate(e.modified)}\n'
            '  ${t('mode')}: ${e.mode}\n'
            '  ${t('path')}: ${e.path}',
            style: opusText(th, size: 13),
          ),
        ),
      );
    }
    if (context.mounted) {
      await inform(
        context,
        th,
        t('infoTitle'),
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        ),
        width: 620,
      );
    }
  }

  Future<void> openEntry(
    BuildContext context,
    ListerState lister,
    Entry e,
  ) async {
    if (e.isDir) {
      await lister.open(e.path);
      return;
    }
    if (Fs.imageExts.contains(e.ext)) {
      final imgs = lister.entries
          .where((x) => !x.isDir && Fs.imageExts.contains(x.ext))
          .map((x) => x.path)
          .toList();
      await showImageViewer(
        context,
        th,
        imgs,
        imgs.indexOf(e.path).clamp(0, imgs.length - 1),
      );
      return;
    }
    final bytes = await readHead(e.path);
    if (!context.mounted) return;
    if (looksLikeText(bytes)) {
      await showTextViewer(context, th, e.path, bytes);
    } else if (!Platform.isAndroid && !Platform.isIOS) {
      await _openWithSystem([e.path]);
    } else {
      await showHexViewer(context, th, e.path, bytes);
    }
  }

  Future<void> _view(BuildContext context, {required bool hex}) async {
    final sel = _needSelection();
    if (sel == null) return;
    for (final e in sel.where((e) => !e.isDir)) {
      final bytes = await readHead(e.path);
      if (!context.mounted) return;
      if (hex) {
        await showHexViewer(context, th, e.path, bytes);
      } else if (looksLikeText(bytes)) {
        await showTextViewer(context, th, e.path, bytes);
      } else if (await confirm(context, th, t('viewer'), t('notText'))) {
        if (!context.mounted) return;
        await showHexViewer(context, th, e.path, bytes);
      }
    }
  }

  Future<void> _show(BuildContext context) async {
    final src = app.src;
    final sel = src.selection
        .where((e) => Fs.imageExts.contains(e.ext))
        .map((e) => e.path)
        .toList();
    final imgs = sel.isNotEmpty
        ? sel
        : src.entries
              .where((x) => !x.isDir && Fs.imageExts.contains(x.ext))
              .map((x) => x.path)
              .toList();
    if (imgs.isEmpty) {
      app.say(t('notImage'));
      return;
    }
    await showImageViewer(context, th, imgs, 0);
  }

  Future<void> _runExternal() async {
    final sel = _needSelection();
    if (sel == null) return;
    if (Platform.isAndroid || Platform.isIOS) {
      app.say(t('desktopOnly'));
      return;
    }
    await _openWithSystem(sel.map((e) => e.path).toList());
  }

  Future<void> _openWithSystem(List<String> paths) async {
    for (final path in paths) {
      if (Platform.isWindows) {
        await Process.start(
          'cmd',
          ['/c', 'start', '', path],
          runInShell: false,
          mode: ProcessStartMode.detached,
        );
      } else if (Platform.isMacOS) {
        await Process.start('open', [path], mode: ProcessStartMode.detached);
      } else {
        await Process.start('xdg-open', [
          path,
        ], mode: ProcessStartMode.detached);
      }
    }
  }

  String expandPlaceholders(String template) {
    String q(String s) =>
        Platform.isWindows ? '"$s"' : "'${s.replaceAll("'", "'\\''")}'";
    final sel = app.src.selection;
    return template
        .replaceAll('{f}', sel.isEmpty ? '' : sel.first.path)
        .replaceAll('{n}', sel.isEmpty ? '' : sel.first.name)
        .replaceAll('{F}', sel.map((e) => q(e.path)).join(' '))
        .replaceAll('{N}', sel.map((e) => q(e.name)).join(' '))
        .replaceAll('{s}', app.src.path)
        .replaceAll('{d}', app.dst.path);
  }

  Future<void> _shell(BuildContext context, String template) async {
    if (template.trim().isEmpty) return;
    final command = expandPlaceholders(template);
    app.say('> $command');
    final ProcessResult r = Platform.isWindows
        ? await Process.run('cmd', [
            '/c',
            command,
          ], workingDirectory: app.src.path)
        : await Process.run('/bin/sh', [
            '-c',
            command,
          ], workingDirectory: app.src.path);
    final out = '${r.stdout}${r.stderr}'.trim();
    app.say(t('shellDone', {'code': r.exitCode}));
    await app.refreshAll();
    if (out.isNotEmpty && context.mounted) {
      await inform(
        context,
        th,
        t('shellOutput'),
        SizedBox(
          height: 360,
          child: SingleChildScrollView(
            child: SelectableText(out, style: opusText(th, size: 12)),
          ),
        ),
        width: 720,
      );
    }
  }

  Future<void> _drives(BuildContext context) async {
    final places = await Fs.places(t);
    if (!context.mounted) return;
    final bookmarks = app.config.bookmarks;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => OpusDialog(
        theme: th,
        title: t('drivesTitle'),
        actions: [
          dlgButton(th, t('addBookmark'), () {
            app.updateConfig(
              (c) => c.bookmarks = [
                ...c.bookmarks.where((b) => b != app.src.path),
                app.src.path,
              ],
            );
            Navigator.pop(ctx);
          }),
          dlgButton(th, t('close'), () => Navigator.pop(ctx), primary: true),
        ],
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, path) in places)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: OpusButton(
                    theme: th,
                    label: '$label   $path',
                    icon: Icons.storage,
                    onTap: () => Navigator.pop(ctx, path),
                  ),
                ),
              if (bookmarks.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(t('bookmarks'), style: opusText(th, color: th.accent)),
                const SizedBox(height: 4),
                for (final b in bookmarks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: OpusButton(
                      theme: th,
                      label: b,
                      icon: Icons.bookmark,
                      onTap: () => Navigator.pop(ctx, b),
                      onSecondary: () {
                        app.updateConfig(
                          (c) => c.bookmarks = c.bookmarks
                              .where((x) => x != b)
                              .toList(),
                        );
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
    if (picked != null) await app.src.open(picked);
  }
}

Future<void> showAbout(BuildContext context, OpusTheme th) => inform(
  context,
  th,
  t('about'),
  Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'VerzeichnisOpus',
        style: opusText(
          th,
          size: 28,
          color: th.accent,
          weight: FontWeight.bold,
        ),
      ),
      Text('Version $appVersion', style: opusText(th, size: 13)),
      const SizedBox(height: 12),
      Text(
        t('aboutText'),
        textAlign: TextAlign.center,
        style: opusText(th, size: 13),
      ),
      const SizedBox(height: 12),
      Text(
        'github.com/dhartmann1979/VerzeichnisOpus',
        style: opusText(th, size: 12, color: th.dirFg),
      ),
    ],
  ),
);

const appVersion = String.fromEnvironment('VO_VERSION', defaultValue: '0.3.0');

String prettyJson(Object o) => const JsonEncoder.withIndent('  ').convert(o);
