/// „Zuletzt verwendet“ wie in GNOME Dateien: liest die gemeinsame Liste
/// ~/.local/share/recently-used.xbel, in die GTK-Programme Dateien eintragen.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'fs.dart';

class RecentFiles {
  static String get file => p.join(
    Platform.environment['XDG_DATA_HOME'] ??
        p.join(Fs.home(), '.local', 'share'),
    'recently-used.xbel',
  );

  static bool get available => Platform.isLinux;

  /// Einträge, neueste zuerst; nur noch vorhandene lokale Dateien.
  static Future<List<Entry>> list({int max = 200}) async {
    String xml;
    try {
      xml = await File(file).readAsString();
    } catch (_) {
      return [];
    }
    final out = <Entry>[];
    final seen = <String>{};
    for (final (path, at) in parse(xml)) {
      if (!seen.add(path)) continue;
      try {
        final st = await FileStat.stat(path);
        if (st.type == FileSystemEntityType.notFound) continue;
        out.add(
          Entry(
            path,
            st.type == FileSystemEntityType.directory,
            st.size,
            at ?? st.modified,
            where: p.dirname(path),
          ),
        );
      } catch (_) {}
      if (out.length >= max) break;
    }
    return out;
  }

  /// (Pfad, Zeitpunkt) aus XBEL, neueste zuerst.
  static List<(String, DateTime?)> parse(String xml) {
    final out = <(String, DateTime?)>[];
    final re = RegExp(r'<bookmark\b([^>]*)>');
    for (final m in re.allMatches(xml)) {
      final attrs = m.group(1)!;
      final href = RegExp(r'href="([^"]*)"').firstMatch(attrs)?.group(1);
      if (href == null || !href.startsWith('file://')) continue;
      final at =
          RegExp(r'visited="([^"]*)"').firstMatch(attrs)?.group(1) ??
          RegExp(r'modified="([^"]*)"').firstMatch(attrs)?.group(1);
      String path;
      try {
        path = Uri.parse(_unescape(href)).toFilePath();
      } catch (_) {
        continue;
      }
      out.add((path, at == null ? null : DateTime.tryParse(at)?.toLocal()));
    }
    out.sort((a, b) {
      final x = a.$2, y = b.$2;
      if (x == null || y == null) return 0;
      return y.compareTo(x);
    });
    return out;
  }

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
}
