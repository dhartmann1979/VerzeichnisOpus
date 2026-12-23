/// Vorschaubilder wie in GNOME Dateien (freedesktop.org Thumbnail Managing
/// Standard): vorhandene Vorschauen aus ~/.cache/thumbnails werden genutzt,
/// fehlende mit den installierten Thumbnailern erzeugt (PDF, Videos,
/// Office, Schriften, RAW-Fotos …) – dieselben, die Nautilus verwendet.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' show md5;
import 'package:path/path.dart' as p;

import 'fs.dart';

class Thumbs {
  static final Map<String, Future<String?>> _cache = {};
  static List<_Thumbnailer>? _thumbnailers;
  static int _running = 0;
  static final List<Completer<void>> _queue = [];

  static bool get available => Platform.isLinux;

  static String get _dir => p.join(
    Platform.environment['XDG_CACHE_HOME'] ?? p.join(Fs.home(), '.cache'),
    'thumbnails',
  );

  /// Pfad eines Vorschaubilds oder null.
  static Future<String?> of(String path) {
    if (!available) return Future.value(null);
    return _cache.putIfAbsent(path, () => _lookup(path));
  }

  static Future<String?> _lookup(String path) async {
    final uri = Uri.file(path).toString();
    final hash = md5.convert(utf8.encode(uri)).toString();
    FileStat st;
    try {
      st = await File(path).stat();
    } catch (_) {
      return null;
    }
    for (final size in ['x-large', 'large', 'normal']) {
      final f = File(p.join(_dir, size, '$hash.png'));
      if (await f.exists() && (await f.stat()).modified.isAfter(st.modified)) {
        return f.path;
      }
    }
    if (await File(p.join(_dir, 'fail', 'gnome-thumbnail-factory', '$hash.png'))
        .exists()) {
      return null;
    }
    return _generate(path, uri, hash);
  }

  static Future<String?> _generate(String path, String uri, String hash) async {
    final mime = await _mime(path);
    if (mime == null) return null;
    final t = (await _load()).where((x) => x.mimeTypes.contains(mime));
    if (t.isEmpty) return null;
    await _acquire();
    try {
      final outDir = Directory(p.join(_dir, 'large'));
      await outDir.create(recursive: true);
      final out = p.join(outDir.path, '$hash.png');
      final tmp = '$out.vo-${DateTime.now().microsecondsSinceEpoch}.png';
      final args = t.first.exec
          .map(
            (a) => a
                .replaceAll('%i', path)
                .replaceAll('%o', tmp)
                .replaceAll('%s', '256')
                .replaceAll('%u', uri)
                .replaceAll('%%', '%'),
          )
          .toList();
      final r = await Process.run(
        args.first,
        args.skip(1).toList(),
      ).timeout(const Duration(seconds: 20));
      final f = File(tmp);
      if (r.exitCode == 0 && await f.exists() && await f.length() > 0) {
        await f.rename(out);
        return out;
      }
      if (await f.exists()) await f.delete();
    } catch (_) {
    } finally {
      _release();
    }
    return null;
  }

  static Future<String?> _mime(String path) async {
    try {
      final r = await Process.run(
        'gio',
        ['info', '-a', 'standard::content-type', path],
        environment: {'LC_ALL': 'C.UTF-8'},
      );
      return RegExp(r'standard::content-type: (\S+)')
          .firstMatch('${r.stdout}')
          ?.group(1);
    } catch (_) {
      return null;
    }
  }

  /// Thumbnailer aus /usr/share/thumbnailers (und den XDG-Datenordnern).
  static Future<List<_Thumbnailer>> _load() async {
    if (_thumbnailers != null) return _thumbnailers!;
    final out = <_Thumbnailer>[];
    final dirs = [
      p.join(
        Platform.environment['XDG_DATA_HOME'] ??
            p.join(Fs.home(), '.local', 'share'),
        'thumbnailers',
      ),
      for (final d
          in (Platform.environment['XDG_DATA_DIRS'] ??
                  '/usr/local/share:/usr/share')
              .split(':'))
        if (d.isNotEmpty) p.join(d, 'thumbnailers'),
    ];
    for (final d in dirs) {
      try {
        await for (final f in Directory(d).list()) {
          if (!f.path.endsWith('.thumbnailer')) continue;
          final t = _Thumbnailer.parse(await File(f.path).readAsString());
          if (t != null) out.add(t);
        }
      } catch (_) {}
    }
    return _thumbnailers = out;
  }

  static Future<void> _acquire() async {
    if (_running < 2) {
      _running++;
      return;
    }
    final c = Completer<void>();
    _queue.add(c);
    await c.future;
    _running++;
  }

  static void _release() {
    _running--;
    if (_queue.isNotEmpty) _queue.removeAt(0).complete();
  }
}

class _Thumbnailer {
  _Thumbnailer(this.exec, this.mimeTypes);
  final List<String> exec;
  final Set<String> mimeTypes;

  static _Thumbnailer? parse(String text) {
    String? exec;
    var mimes = <String>{};
    for (final line in const LineSplitter().convert(text)) {
      if (line.startsWith('Exec=')) exec = line.substring(5).trim();
      if (line.startsWith('MimeType=')) {
        mimes = line.substring(9).split(';').where((m) => m.isNotEmpty).toSet();
      }
    }
    if (exec == null || mimes.isEmpty) return null;
    final args = _split(exec);
    if (args.isEmpty) return null;
    return _Thumbnailer(args, mimes);
  }

  /// Einfaches Zerlegen nach Desktop-Entry-Regeln (Anführungszeichen).
  static List<String> _split(String s) {
    final out = <String>[];
    final cur = StringBuffer();
    var quoted = false;
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (c == '"') {
        quoted = !quoted;
      } else if (c == ' ' && !quoted) {
        if (cur.isNotEmpty) out.add(cur.toString());
        cur.clear();
      } else {
        cur.write(c);
      }
    }
    if (cur.isNotEmpty) out.add(cur.toString());
    return out;
  }
}
