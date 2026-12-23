/// Dateisystem-Funktionen: Auflisten, Kopieren, Verschieben, Löschen.
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class Entry {
  Entry(
    this.path,
    this.isDir,
    this.size,
    this.modified, {
    this.isLink = false,
    this.mode = '',
    this.kind,
    this.where,
    this.label,
    this.contentType,
  });
  final String path;
  final bool isDir;
  final int size;
  final DateTime modified;
  final bool isLink;
  final String mode;

  /// Art des Eintrags bei virtuellen Orten („host:nas“, „share“ …).
  final String? kind;

  /// Bei Suchergebnissen: Ordner relativ zum Suchbeginn.
  final String? where;

  /// Anzeigename, wenn er nicht aus dem Pfad hervorgeht (GVfs-URIs).
  final String? label;

  /// MIME-Typ, falls bekannt (GVfs).
  final String? contentType;
  int? dirSize; // per „Größe“ berechnet

  String get name {
    if (label != null) return label!;
    final b = p.basename(path);
    return b.isEmpty ? path : b;
  }

  bool get hidden => name.startsWith('.');
  String get ext {
    final e = p.extension(name).toLowerCase();
    if (e.isNotEmpty || contentType == null) return e;
    // Google-Dokumente u. ä. haben keine Endung – Typ aus dem MIME-Typ
    return _mimeExt[contentType] ?? '';
  }

  static const _mimeExt = {
    'application/vnd.google-apps.document': '.docx',
    'application/vnd.google-apps.spreadsheet': '.xlsx',
    'application/vnd.google-apps.presentation': '.pptx',
    'application/vnd.google-apps.drawing': '.svg',
    'application/pdf': '.pdf',
    'text/plain': '.txt',
    'image/jpeg': '.jpg',
    'image/png': '.png',
  };
}

enum ConflictChoice { replace, replaceAll, skip, skipAll, abort }

class OpCancelled implements Exception {}

typedef Progress = void Function(String current, int done, int total);
typedef ConflictResolver = Future<ConflictChoice> Function(String name);

class Fs {
  static Future<List<Entry>> list(String dir) async {
    final out = <Entry>[];
    await for (final e in Directory(dir).list(followLinks: false)) {
      try {
        var type = await FileSystemEntity.type(e.path, followLinks: true);
        final isLink = e is Link;
        final st = await FileStat.stat(e.path);
        out.add(
          Entry(
            e.path,
            type == FileSystemEntityType.directory,
            type == FileSystemEntityType.file ? st.size : 0,
            st.modified,
            isLink: isLink,
            mode: st.modeString(),
          ),
        );
      } catch (_) {
        out.add(
          Entry(e.path, false, 0, DateTime.fromMillisecondsSinceEpoch(0)),
        );
      }
    }
    return out;
  }

  /// Zählt Dateien rekursiv, damit der Fortschritt korrekt angezeigt wird.
  static Future<int> countFiles(List<String> paths) async {
    var n = 0;
    for (final s in paths) {
      if (await FileSystemEntity.isDirectory(s)) {
        await for (final e in Directory(
          s,
        ).list(recursive: true, followLinks: false)) {
          if (e is! Directory) n++;
        }
      } else {
        n++;
      }
    }
    return n;
  }

  static Future<(int bytes, int files)> dirSize(String dir) async {
    var bytes = 0, files = 0;
    try {
      await for (final e in Directory(
        dir,
      ).list(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            bytes += await e.length();
          } catch (_) {}
          files++;
        }
      }
    } catch (_) {}
    return (bytes, files);
  }

  static Future<int> transfer({
    required List<String> sources,
    required String destDir,
    required bool move,
    required ConflictResolver onConflict,
    required Progress onProgress,
    required bool Function() cancelled,
    bool askOverwrite = true,
    String Function(String name)? rename,
  }) async {
    final total = await countFiles(sources);
    var done = 0;
    var count = 0;
    ConflictChoice? sticky;

    Future<bool> mayWrite(String target) async {
      if (await FileSystemEntity.type(target, followLinks: false) ==
          FileSystemEntityType.notFound) {
        return true;
      }
      if (!askOverwrite) return true;
      if (sticky == ConflictChoice.replaceAll) return true;
      if (sticky == ConflictChoice.skipAll) return false;
      final c = await onConflict(p.basename(target));
      switch (c) {
        case ConflictChoice.abort:
          throw OpCancelled();
        case ConflictChoice.replaceAll:
        case ConflictChoice.skipAll:
          sticky = c;
          return c == ConflictChoice.replaceAll;
        case ConflictChoice.replace:
          return true;
        case ConflictChoice.skip:
          return false;
      }
    }

    Future<void> copyFile(File src, String target) async {
      if (cancelled()) throw OpCancelled();
      onProgress(src.path, done, total);
      if (await mayWrite(target)) {
        await Directory(p.dirname(target)).create(recursive: true);
        if (move) {
          try {
            await src.rename(target);
          } on FileSystemException {
            await src.copy(target);
            await src.delete();
          }
        } else {
          await src.copy(target);
          try {
            await File(target).setLastModified(await src.lastModified());
          } catch (_) {}
        }
      }
      done++;
    }

    Future<void> copyAny(String src, String target) async {
      final type = await FileSystemEntity.type(src, followLinks: false);
      if (type == FileSystemEntityType.directory) {
        if (p.isWithin(src, target) || p.equals(src, target)) {
          throw FileSystemException('Ziel liegt innerhalb der Quelle', target);
        }
        if (move &&
            await FileSystemEntity.type(target) ==
                FileSystemEntityType.notFound) {
          try {
            await Directory(src).rename(target);
            done += await countFiles([target]);
            return;
          } on FileSystemException {
            // anderes Laufwerk: rekursiv kopieren
          }
        }
        await Directory(target).create(recursive: true);
        await for (final e in Directory(src).list(followLinks: false)) {
          await copyAny(e.path, p.join(target, p.basename(e.path)));
        }
        if (move) await Directory(src).delete(recursive: true);
      } else if (type == FileSystemEntityType.link) {
        if (await mayWrite(target)) {
          final l = Link(src);
          final to = await l.target();
          if (await FileSystemEntity.type(target, followLinks: false) !=
              FileSystemEntityType.notFound) {
            await File(target).delete();
          }
          await Link(target).create(to);
          if (move) await l.delete();
        }
        done++;
      } else {
        await copyFile(File(src), target);
      }
    }

    for (final s in sources) {
      final name = rename != null ? rename(p.basename(s)) : p.basename(s);
      await copyAny(s, p.join(destDir, name));
      count++;
    }
    onProgress('', total, total);
    return count;
  }

  static Future<int> delete(
    List<String> paths,
    Progress onProgress,
    bool Function() cancelled,
  ) async {
    var n = 0;
    for (final s in paths) {
      if (cancelled()) throw OpCancelled();
      onProgress(s, n, paths.length);
      final type = await FileSystemEntity.type(s, followLinks: false);
      if (type == FileSystemEntityType.directory) {
        await Directory(s).delete(recursive: true);
      } else if (type == FileSystemEntityType.link) {
        await Link(s).delete();
      } else {
        await File(s).delete();
      }
      n++;
    }
    return n;
  }

  /// Findet einen freien Namen wie „Datei Kopie.txt“, „Datei Kopie 2.txt“ …
  static String uniqueName(String dir, String name, String suffix) {
    final ext = p.extension(name);
    final base = p.basenameWithoutExtension(name);
    var candidate = '$base $suffix$ext';
    var i = 2;
    while (FileSystemEntity.typeSync(
          p.join(dir, candidate),
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound) {
      candidate = '$base $suffix $i$ext';
      i++;
    }
    return candidate;
  }

  static String home() {
    if (Platform.isWindows) {
      return Platform.environment['USERPROFILE'] ?? 'C:\\';
    }
    return Platform.environment['HOME'] ?? '/';
  }

  static String expand(String path) {
    var s = path.trim();
    if (s == '~') return home();
    if (s.startsWith('~/') || s.startsWith('~\\')) {
      s = p.join(home(), s.substring(2));
    }
    return s;
  }

  static String root(String path) {
    if (Platform.isWindows) {
      final r = p.rootPrefix(path);
      return r.isEmpty ? 'C:\\' : r;
    }
    if (Platform.isAndroid && path.startsWith('/storage/emulated/0')) {
      return '/storage/emulated/0';
    }
    return '/';
  }

  static Future<String> defaultStart() async {
    if (Platform.isAndroid) {
      if (await Directory('/storage/emulated/0').exists()) {
        return '/storage/emulated/0';
      }
      return (await getApplicationDocumentsDirectory()).path;
    }
    if (Platform.isIOS) return (await getApplicationDocumentsDirectory()).path;
    return home();
  }

  static Future<List<(String label, String path)>> places(
    String Function(String) t,
  ) async {
    final out = <(String, String)>[];
    if (Platform.isWindows) {
      for (var c = 'A'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++) {
        final d = '${String.fromCharCode(c)}:\\';
        if (await Directory(d).exists()) {
          out.add(('${String.fromCharCode(c)}:', d));
        }
      }
    } else if (Platform.isAndroid) {
      for (final d in ['/storage/emulated/0', '/sdcard']) {
        if (await Directory(d).exists()) {
          out.add(('Interner Speicher', d));
          break;
        }
      }
      try {
        await for (final e in Directory('/storage').list()) {
          final n = p.basename(e.path);
          if (n != 'emulated' && n != 'self') out.add(('SD: $n', e.path));
        }
      } catch (_) {}
    } else if (Platform.isMacOS) {
      out.add(('/', '/'));
      try {
        await for (final e in Directory('/Volumes').list()) {
          out.add((p.basename(e.path), e.path));
        }
      } catch (_) {}
    } else if (Platform.isLinux) {
      out.add(('/', '/'));
      final user = Platform.environment['USER'] ?? '';
      for (final base in ['/media/$user', '/run/media/$user', '/mnt']) {
        try {
          await for (final e in Directory(base).list()) {
            if (e is Directory) out.add((p.basename(e.path), e.path));
          }
        } catch (_) {}
      }
    }
    if (!Platform.isIOS && !Platform.isAndroid) {
      out.add((t('home'), home()));
      for (final (k, sub) in [
        ('documents', 'Documents'),
        ('downloads', 'Downloads'),
      ]) {
        final d = p.join(home(), sub);
        if (await Directory(d).exists()) out.add((t(k), d));
      }
    }
    try {
      out.add((
        t('documents'),
        (await getApplicationDocumentsDirectory()).path,
      ));
    } catch (_) {}
    return out;
  }

  /// Einfaches Wildcard-Matching (*, ?, auch mehrere Muster mit | oder ;).
  static bool matches(String name, String pattern) {
    final pats = pattern
        .split(RegExp(r'[|;,]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    for (final pat in pats) {
      final re = RegExp(
        '^${RegExp.escape(pat).replaceAll(r'\*', '.*').replaceAll(r'\?', '.')}\$',
        caseSensitive: false,
      );
      if (re.hasMatch(name)) return true;
    }
    return false;
  }

  static String fmtSize(int b) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double v = b.toDouble();
    var i = 0;
    while (v >= 1024 && i < units.length - 1) {
      v /= 1024;
      i++;
    }
    return i == 0 ? '$b B' : '${v.toStringAsFixed(v < 10 ? 1 : 0)} ${units[i]}';
  }

  static String fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year % 100 < 10 ? '0' : ''}${d.year % 100} ${two(d.hour)}:${two(d.minute)}';
  }

  static const imageExts = {
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.bmp',
    '.wbmp',
    '.ico',
  };
}
