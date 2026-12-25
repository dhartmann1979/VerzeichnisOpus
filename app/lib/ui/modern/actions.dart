/// Dateiaktionen des modernen Layouts: Öffnen, Zwischenablage, Papierkorb,
/// Archive, Eigenschaften – lokal, im Netzwerk und in der Cloud.
library;

import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../i18n.dart';
import '../../services/cloud.dart';
import '../../services/remote.dart';
import '../../services/executor.dart';
import '../../services/fs.dart';
import '../../services/system.dart';
import '../../services/vfs.dart';
import '../../state/app_state.dart';
import '../../state/lister.dart';
import '../dialogs.dart';
import '../effects.dart';
import 'widgets.dart';
import '../night_icon.dart';

class FileActions {
  FileActions(this.app, this.exec);
  final AppState app;
  final Executor exec;

  ListerState get cur => app.src;

  Future<void> open(
    BuildContext context,
    ListerState l,
    Entry e, {
    bool newTab = false,
  }) async {
    if (e.isDir) {
      if (newTab) {
        await app.newTab(e.path, activate: false);
      } else {
        await l.open(e.path);
        if (l.error != null) app.say(t('noAccess', {'e': l.error}));
      }
      return;
    }
    final remoteFs = RemoteFs.of(e.path);
    if (remoteFs != null) {
      // Cloud-/GVfs-Datei: in den Zwischenspeicher laden und öffnen
      final tmp = await Directory.systemTemp.createTemp('vo-cloud');
      app.setProgress(0, '${t('downloading')} ${e.name}');
      try {
        await remoteFs.download(
          e,
          tmp.path,
          onBytes: (d, tot) => app.setProgress(tot == 0 ? null : d / tot),
        );
        app.setProgress(null, t('ready'));
        await SystemService.openWithSystem(p.join(tmp.path, e.name));
      } catch (err) {
        app.setProgress(null, t('error', {'e': err}));
      }
      return;
    }
    if (!context.mounted) return;
    await exec.openEntry(context, l, e);
  }

  // ------------------------------------------------------- Zwischenablage

  void copy({bool cut = false}) {
    final sel = cur.selection;
    if (sel.isEmpty) return;
    app.clipboard = FileClipboard(sel.map((e) => e.path).toList(), cut: cut);
    Clipboard.setData(ClipboardData(text: sel.map((e) => e.path).join('\n')));
    app.say(t(cut ? 'cutN' : 'copiedClip', {'n': sel.length}));
  }

  Future<void> paste(BuildContext context, [ListerState? into]) async {
    final c = app.clipboard;
    final target = into ?? cur;
    if (c == null || c.paths.isEmpty || target.isSearch) return;
    if (Vfs.isNetwork(target.path) ||
        Vfs.isRecent(target.path) ||
        Vfs.isRemoteUrl(target.path)) {
      return;
    }
    await transfer(context, c.paths, target.path, move: c.cut);
    if (c.cut) app.clipboard = null;
  }

  /// Kopiert/verschiebt – auch zwischen lokal, Netzwerk und Cloud.
  Future<void> transfer(
    BuildContext context,
    List<String> paths,
    String dest, {
    required bool move,
  }) async {
    if (paths.isEmpty) return;
    final cloudSrc = paths.any(RemoteFs.isRemote);
    final cloudDst = RemoteFs.isRemote(dest);
    if (!cloudSrc && !cloudDst) {
      // Gleicher Ordner beim Einfügen → Duplikat mit „Kopie“
      if (!move && paths.every((s) => p.equals(p.dirname(s), dest))) {
        for (final s in paths) {
          final name = Fs.uniqueName(
            dest,
            p.basename(s),
            lang == 'de' ? 'Kopie' : 'copy',
          );
          await Fs.transfer(
            sources: [s],
            destDir: dest,
            move: false,
            rename: (_) => name,
            askOverwrite: false,
            onConflict: (_) async => ConflictChoice.skip,
            onProgress: (_, _, _) {},
            cancelled: () => false,
          );
        }
        await app.refreshAll();
        return;
      }
      if (move && paths.every((s) => p.equals(p.dirname(s), dest))) return;
      await exec.transferPaths(context, paths, dest, move: move);
      return;
    }
    final dstFs = RemoteFs.of(dest);
    app.cancelRequested = false;
    var n = 0;
    try {
      for (final s in paths) {
        final name = _entryFor(s).name;
        app.setProgress(
          n / paths.length,
          '${cloudDst ? t('uploading') : t('downloading')} $name',
        );
        void bytes(int d, int tot) =>
            app.setProgress(tot == 0 ? null : (n + d / tot) / paths.length);
        final srcFs = RemoteFs.of(s);
        if (dstFs != null && srcFs == null) {
          await dstFs.upload(
            s,
            dest,
            onBytes: bytes,
            cancelled: () => app.cancelRequested,
          );
          if (move) await Fs.delete([s], (_, _, _) {}, () => false);
        } else if (dstFs == null) {
          final e = _entryFor(s);
          await srcFs!.download(
            e,
            dest,
            onBytes: bytes,
            cancelled: () => app.cancelRequested,
          );
          if (move) await srcFs.delete(s);
        } else {
          final tmp = await Directory.systemTemp.createTemp('vo-cloud');
          final e = _entryFor(s);
          await srcFs!.download(e, tmp.path, onBytes: bytes);
          await dstFs.upload(p.join(tmp.path, e.name), dest, onBytes: bytes);
          await tmp.delete(recursive: true);
          if (move) await srcFs.delete(s);
        }
        n++;
      }
      app.setProgress(
        null,
        move ? t('moved', {'n': n}) : t('copied', {'n': n}),
      );
    } on OpCancelled {
      app.setProgress(null, t('abort'));
    } catch (e) {
      app.setProgress(null, t('error', {'e': e}));
    }
    await app.refreshAll();
  }

  Entry _entryFor(String path) {
    for (final pn in app.panes) {
      for (final l in pn.tabs) {
        for (final e in l.entries) {
          if (e.path == path) return e;
        }
      }
    }
    return Entry(path, false, 0, DateTime.now());
  }

  // ------------------------------------------------------------ Löschen

  Future<void> trash(BuildContext context, {bool permanent = false}) async {
    final sel = cur.selection;
    if (sel.isEmpty) return;
    final paths = sel.map((e) => e.path).toList();
    final cloud = paths.any(RemoteFs.isRemote);
    final inTrash =
        SystemService.trashDir() != null &&
        p.isWithin(SystemService.trashDir()!, paths.first);
    final useTrash =
        !permanent &&
        !cloud &&
        !inTrash &&
        SystemService.hasTrash &&
        !paths.first.startsWith('/run/user/');
    if (!useTrash || app.config.confirmDelete && permanent) {
      final list =
          sel.take(10).map((e) => '• ${e.name}').join('\n') +
          (sel.length > 10 ? '\n…' : '');
      if (!context.mounted) return;
      final ok = await confirm(
        context,
        app.theme,
        cloud ? t('deleteCloud') : t('deletePermanent'),
        t('confirmDelete', {'n': sel.length, 'list': list}),
      );
      if (!ok) return;
    }
    try {
      if (cloud) {
        for (final s in paths) {
          await RemoteFs.of(s)!.delete(s);
        }
        app.say(t('deleted', {'n': paths.length}));
      } else if (useTrash) {
        await SystemService.trash(paths);
        app.say(t('trashed', {'n': paths.length}));
      } else {
        await Fs.delete(paths, (_, _, _) {}, () => false);
        app.say(t('deleted', {'n': paths.length}));
      }
    } catch (e) {
      app.say(t('error', {'e': e}));
    }
    await app.refreshAll();
  }

  // ------------------------------------------------------ Anlegen/Umbenennen

  Future<void> newFolder(BuildContext context) async {
    final l = cur;
    final name = await askText(
      context,
      app.theme,
      t('makedirTitle'),
      label: t('name'),
      initial: t('newFolderName'),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      String created;
      final remoteDir = RemoteFs.of(l.path);
      if (remoteDir != null) {
        created = await remoteDir.mkdir(l.path, name.trim());
      } else {
        created = p.join(l.path, name.trim());
        await Directory(created).create();
      }
      await l.refresh();
      l.selected
        ..clear()
        ..add(created);
      l.reapply();
    } catch (e) {
      app.say(t('error', {'e': e}));
    }
  }

  /// Neues Dokument aus einer Vorlage (wie in GNOME Dateien).
  Future<void> newFromTemplate(String template) async {
    final l = cur;
    final base = p.basenameWithoutExtension(template);
    final ext = p.extension(template);
    var target = p.join(l.path, '$base$ext');
    for (
      var i = 2;
      await FileSystemEntity.type(target) != FileSystemEntityType.notFound;
      i++
    ) {
      target = p.join(l.path, '$base ($i)$ext');
    }
    try {
      await File(template).copy(target);
      await l.refresh();
      l.selected
        ..clear()
        ..add(target);
      l.reapply();
    } catch (e) {
      app.say(t('error', {'e': e}));
    }
  }

  Future<void> rename(BuildContext context) async {
    final l = cur;
    final sel = l.selection;
    if (sel.isEmpty) return;
    if (!RemoteFs.isRemote(l.path)) {
      if (sel.length > 1) {
        await _batchRename(context, sel);
        return;
      }
      await exec.run(context, 'rename');
      return;
    }
    for (final e in sel) {
      if (!context.mounted) return;
      final name = await askText(
        context,
        app.theme,
        t('renameTitle'),
        initial: e.name,
        label: t('newName'),
        selectBase: true,
      );
      if (name == null || name.trim().isEmpty || name == e.name) continue;
      await RemoteFs.of(e.path)!.rename(e.path, name.trim());
    }
    await l.refresh();
  }

  /// Mehrere Dateien auf einmal umbenennen: Muster mit # (Zähler) und * (alter Name).
  Future<void> _batchRename(BuildContext context, List<Entry> sel) async {
    final pattern = await askText(
      context,
      app.theme,
      t('batchRename', {'n': sel.length}),
      label: t('batchRenameHint'),
      initial: '* (#)',
    );
    if (pattern == null || pattern.trim().isEmpty) return;
    final digits = sel.length.toString().length;
    var i = 1;
    try {
      for (final e in sel) {
        final base = p.basenameWithoutExtension(e.name);
        final ext = e.isDir ? '' : p.extension(e.name);
        var nn = pattern
            .replaceAll('*', base)
            .replaceAll('#', i.toString().padLeft(digits, '0'));
        if (!nn.contains('.') || e.isDir) nn = '$nn$ext';
        final target = p.join(p.dirname(e.path), nn);
        if (target != e.path) {
          e.isDir
              ? await Directory(e.path).rename(target)
              : await File(e.path).rename(target);
        }
        i++;
      }
      app.say(t('renamedN', {'n': i - 1}));
    } catch (e) {
      app.say(t('error', {'e': e}));
    }
    await cur.refresh();
  }

  // ----------------------------------------------------------- Archive

  Future<void> compress(BuildContext context) async {
    final l = cur;
    final sel = l.selection;
    if (sel.isEmpty || l.isVirtual) return;
    final suggested = sel.length == 1
        ? '${p.basenameWithoutExtension(sel.first.name)}.zip'
        : t('archiveName');
    final name = await askText(
      context,
      app.theme,
      t('compress'),
      initial: suggested,
      label: t('name'),
      selectBase: true,
    );
    if (name == null || name.trim().isEmpty) return;
    final out = p.join(
      l.path,
      name.trim().endsWith('.zip') ? name.trim() : '${name.trim()}.zip',
    );
    app.setProgress(null, '${t('compressing')} …');
    try {
      final enc = ZipFileEncoder()..create(out);
      for (final e in sel) {
        e.isDir
            ? await enc.addDirectory(Directory(e.path))
            : await enc.addFile(File(e.path));
      }
      await enc.close();
      app.setProgress(null, t('compressed', {'name': p.basename(out)}));
    } catch (e) {
      app.setProgress(null, t('error', {'e': e}));
    }
    await l.refresh();
  }

  static bool canExtract(Entry e) =>
      !e.isDir &&
      const {'.zip', '.tar', '.gz', '.tgz', '.bz2', '.xz'}.contains(e.ext);

  Future<void> extract(BuildContext context) async {
    final l = cur;
    for (final e in l.selection.where(canExtract)) {
      var base = p.basenameWithoutExtension(e.name);
      if (base.endsWith('.tar')) base = p.basenameWithoutExtension(base);
      final dest = p.join(
        l.path,
        Fs.uniqueName(l.path, base, '').trim().replaceAll(RegExp(r'\s+$'), ''),
      );
      final target = await Directory(dest).exists()
          ? p.join(l.path, Fs.uniqueName(l.path, base, '2'))
          : dest;
      app.setProgress(null, '${t('extracting')} ${e.name}');
      try {
        await extractFileToDisk(e.path, target);
        app.setProgress(null, t('extracted', {'name': p.basename(target)}));
      } catch (err) {
        app.setProgress(null, t('error', {'e': err}));
      }
    }
    await l.refresh();
  }

  // ------------------------------------------------------- Eigenschaften

  Future<void> properties(BuildContext context, [Entry? only]) async {
    final l = cur;
    final sel = only != null
        ? [only]
        : (l.selection.isEmpty ? <Entry>[] : l.selection);
    final th = app.theme;
    final isFolderItself = sel.isEmpty;
    final path = isFolderItself ? l.path : sel.first.path;
    final title = isFolderItself
        ? Vfs.title(l.path, t)
        : (sel.length == 1 ? sel.first.name : t('nItems', {'n': sel.length}));
    var bytes = 0, files = 0, dirs = 0;
    final local = !Vfs.isVirtual(path);
    if (local) {
      for (final s in isFolderItself ? [l.path] : sel.map((e) => e.path)) {
        final type = await FileSystemEntity.type(s);
        if (type == FileSystemEntityType.directory) {
          dirs++;
          final (b, f) = await Fs.dirSize(s);
          bytes += b;
          files += f;
        } else {
          bytes += await File(s).length();
          files++;
        }
      }
    } else {
      for (final e in sel) {
        bytes += e.size;
        e.isDir ? dirs++ : files++;
      }
    }
    FileStat? st;
    if (local) st = await FileStat.stat(path);
    final usage = local ? await SystemService.diskUsage(path) : null;
    final (icon, color) = isFolderItself
        ? (Icons.folder_rounded, th.dirFg)
        : sel.length == 1
        ? fileIcon(sel.first, th)
        : (Icons.content_copy_rounded, th.accent);
    if (!context.mounted) return;
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              k,
              style: nightText(
                th,
                size: 13,
                color: th.listFg.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(child: SelectableText(v, style: nightText(th, size: 13))),
        ],
      ),
    );
    await inform(
      context,
      th,
      t('properties'),
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: NightIcon(icon, size: 72, color: color)),
            const SizedBox(height: 6),
            Center(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: nightText(th, size: 16, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: th.buttonBg,
                borderRadius: th.round(12),
              ),
              child: Column(
                children: [
                  row(t('size'), '${Fs.fmtSize(bytes)} ($bytes ${t('bytes')})'),
                  if (dirs > 0 || files > 1)
                    row(
                      t('contents'),
                      t('contentsVal', {'f': files, 'd': dirs}),
                    ),
                  row(
                    t('path'),
                    CloudService.isCloud(path)
                        ? CloudService.instance.displayPath(path)
                        : Vfs.isVirtual(path)
                        ? Vfs.crumbs(
                            Vfs.parent(path),
                            t,
                          ).map((c) => c.$1).join(' › ')
                        : p.dirname(path),
                  ),
                  if (st != null) row(t('modified'), Fs.fmtDate(st.modified)),
                  if (st != null) row(t('accessed'), Fs.fmtDate(st.accessed)),
                  if (st != null) row(t('mode'), st.modeString()),
                  if (usage != null)
                    row(
                      t('freeSpace'),
                      t('freeOf', {
                        'free': Fs.fmtSize(usage.$2),
                        'total': Fs.fmtSize(usage.$1),
                      }),
                    ),
                ],
              ),
            ),
            if (usage != null) ...[
              const SizedBox(height: 10),
              UsageBar(theme: th, value: 1 - usage.$2 / usage.$1, height: 6),
            ],
          ],
        ),
      ),
      width: 520,
    );
  }

  // ------------------------------------------------------------ Diverses

  void copyPath() {
    final sel = cur.selection;
    final text = sel.isEmpty ? cur.path : sel.map((e) => e.path).join('\n');
    Clipboard.setData(ClipboardData(text: text));
    app.say(t('pathCopied'));
  }

  void bookmark([String? path]) {
    final pth = path ?? cur.path;
    app.updateConfig(
      (c) => c.bookmarks = [...c.bookmarks.where((b) => b != pth), pth],
    );
    app.say(t('bookmarkAdded', {'name': Vfs.title(pth, t)}));
  }
}
