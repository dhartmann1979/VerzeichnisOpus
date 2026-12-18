/// GVfs/GIO-Anbindung (Linux): alles, was GNOME Files (Nautilus) kann.
///
/// * **Orte** aus `gio mount -li`: GNOME-Online-Konten (Google Drive,
///   OneDrive, Nextcloud/ownCloud per WebDAV …), Handys (MTP), iPhone/iPad
///   (AFC), Kameras (PTP/gphoto2), eingehängte Netzwerkfreigaben, Archive.
/// * **Dateizugriff über URIs** (`gio list/copy/mkdir/rename/trash`) für
///   Backends, deren FUSE-Pfade unlesbar sind (Google Drive benennt Dateien
///   dort nach ihrer ID) oder wenn gvfsd-fuse fehlt.
/// * Alle anderen GVfs-Orte werden wie bisher über ihren lokalen
///   FUSE-Pfad (/run/user/UID/gvfs/…) mit normalem Dateizugriff genutzt.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'fs.dart';
import 'remote.dart';

enum GioKind { account, phone, camera, network, archive, other }

class GioPlace {
  GioPlace({
    required this.name,
    required this.uri,
    required this.kind,
    this.mounted = false,
    this.localPath,
    this.canUnmount = false,
    this.canEject = false,
    this.provider = '',
  });

  final String name;

  /// Wurzel des Orts (activation_root bzw. Mount-Wurzel).
  final String uri;
  final GioKind kind;
  bool mounted;

  /// FUSE-Pfad, falls vorhanden.
  String? localPath;
  bool canUnmount;
  bool canEject;

  /// Volume-Monitor bzw. Schema: Goa, MTP, Afc, GPhoto2, smb …
  final String provider;

  String get scheme => Uri.tryParse(uri)?.scheme ?? '';

  /// Pfad, den die Oberfläche öffnet.
  String get openPath =>
      GioFs.useUri(uri) || localPath == null ? uri : localPath!;
}

class GioFs implements RemoteFs {
  GioFs._();
  static final GioFs instance = GioFs._();

  /// Backends, deren FUSE-Pfade nicht menschenlesbar sind.
  static const uriSchemes = {'google-drive', 'onedrive'};

  /// Alle GVfs-Schemas, die VerzeichnisOpus öffnen kann.
  static const allSchemes = {
    'smb', 'sftp', 'ssh', 'ftp', 'ftps', 'dav', 'davs', 'nfs', 'afp', //
    'google-drive', 'onedrive', 'mtp', 'afc', 'gphoto2', 'archive', 'cdda',
    'admin',
  };

  /// Orte ohne FUSE-Pfad (gvfsd-fuse fehlt) – laufen ebenfalls über URIs.
  static final Set<String> _noFuse = {};

  /// Anzeigenamen aus den Listen (URI → Name), für Brotkrumen und Titel.
  static final Map<String, String> names = {};

  static bool get available => Platform.isLinux;

  /// Ort hat keinen FUSE-Pfad: künftig über URIs bedienen.
  static void markNoFuse(String uri) => _noFuse.add(_strip(uri));

  static bool isGioUri(String path) {
    final i = path.indexOf('://');
    if (i <= 0) return false;
    return allSchemes.contains(path.substring(0, i).toLowerCase());
  }

  /// Wird dieser Ort über URIs statt über FUSE bedient?
  static bool useUri(String path) {
    if (!available || !isGioUri(path)) return false;
    final s = path.substring(0, path.indexOf('://')).toLowerCase();
    if (uriSchemes.contains(s)) return true;
    return _noFuse.any((r) => path == r || path.startsWith(r));
  }

  static String _strip(String u) =>
      u.endsWith('/') && !u.endsWith('://') ? u.substring(0, u.length - 1) : u;

  /// UTF-8 erzwingen, die Sprache (für Anzeigenamen) aber beibehalten.
  static final Map<String, String> _env = () {
    final e = Platform.environment;
    final cur = e['LC_ALL'] ?? e['LC_MESSAGES'] ?? e['LANG'] ?? '';
    if (cur.toUpperCase().contains('UTF-8') ||
        cur.toUpperCase().contains('UTF8')) {
      return <String, String>{};
    }
    final lang = cur.split('.').first;
    return {'LC_ALL': lang.isEmpty || lang == 'C' ? 'C.UTF-8' : '$lang.UTF-8'};
  }();

  static Future<ProcessResult> _gio(List<String> args) =>
      Process.run('gio', args, environment: _env, stdoutEncoding: utf8);

  static Future<void> _must(List<String> args) async {
    final r = await _gio(args);
    if (r.exitCode != 0) {
      throw FileSystemException(_err('${r.stderr}'), args.last);
    }
  }

  static String _err(String s) => s
      .split('\n')
      .where((l) => l.trim().isNotEmpty && !l.contains('WARNING'))
      .join(' ')
      .replaceFirst(RegExp(r'^gio: \S+: '), '')
      .trim();

  // ------------------------------------------------------------------ Orte

  /// Liest Volumes und Mounts aus `gio mount -li`.
  static Future<List<GioPlace>> places() async {
    if (!available) return [];
    ProcessResult r;
    try {
      r = await _gio(['mount', '-li']);
    } catch (_) {
      return [];
    }
    if (r.exitCode != 0) return [];
    final out = parseMountList('${r.stdout}');
    for (final pl in out) {
      names[_strip(pl.uri)] = pl.name;
    }
    for (final pl in out.where((x) => x.mounted && !useUri(x.uri))) {
      pl.localPath = await localPath(pl.uri);
      if (pl.localPath == null) _noFuse.add(_strip(pl.uri));
    }
    return out;
  }

  /// Zerlegt die Ausgabe von `gio mount -li` (öffentlich für Tests).
  static List<GioPlace> parseMountList(String text) {
    final volumes = <GioPlace>[];
    final mounts = <GioPlace>[];
    String? kindOf;
    String? name;
    String? uri;
    var isMount = false;
    var canUnmount = false, canEject = false;
    String monitor = '';

    void flush() {
      if (kindOf == null || name == null || uri == null) {
        kindOf = null;
        return;
      }
      final u = uri;
      final scheme = Uri.tryParse(u)?.scheme ?? '';
      // Lokale Datenträger (UDisks2, file://) zeigt die Laufwerksliste
      if (monitor.contains('UDisks2') || scheme == 'file' || scheme.isEmpty) {
        kindOf = null;
        return;
      }
      final kind = monitor.contains('Goa')
          ? GioKind.account
          : monitor.contains('MTP') || monitor.contains('Afc')
          ? GioKind.phone
          : monitor.contains('GPhoto2')
          ? GioKind.camera
          : switch (scheme) {
              'google-drive' || 'onedrive' => GioKind.account,
              'mtp' || 'afc' => GioKind.phone,
              'gphoto2' => GioKind.camera,
              'archive' => GioKind.archive,
              'smb' ||
              'sftp' ||
              'ftp' ||
              'ftps' ||
              'dav' ||
              'davs' ||
              'nfs' ||
              'afp' => GioKind.network,
              _ => GioKind.other,
            };
      final pl = GioPlace(
        name: name,
        uri: u,
        kind: kind,
        mounted: isMount,
        canUnmount: canUnmount,
        canEject: canEject,
        provider: monitor.isEmpty ? scheme : monitor,
      );
      (isMount ? mounts : volumes).add(pl);
      kindOf = null;
    }

    for (final raw in text.split('\n')) {
      final line = raw.trim();
      final head = RegExp(r'^(Drive|Volume|Mount)\(\d+\):\s*(.*)$')
          .firstMatch(line);
      if (head != null) {
        flush();
        kindOf = head.group(1);
        isMount = kindOf == 'Mount';
        monitor = '';
        canUnmount = false;
        canEject = false;
        uri = null;
        if (kindOf == 'Drive') {
          kindOf = null; // Laufwerke selbst interessieren nicht
          continue;
        }
        var n = head.group(2)!;
        if (isMount) {
          final arrow = n.lastIndexOf(' -> ');
          if (arrow > 0) {
            uri = n.substring(arrow + 4).trim();
            n = n.substring(0, arrow);
          }
        }
        name = n.trim();
        continue;
      }
      if (kindOf == null) continue;
      if (line.startsWith('Type:')) {
        final m = RegExp(r'\((\w+)\)').firstMatch(line);
        monitor = m?.group(1) ?? line.substring(5).trim();
      } else if (line.startsWith('activation_root=')) {
        uri = line.substring('activation_root='.length).trim();
      } else if (line.startsWith('default_location=') && uri == null) {
        uri = line.substring('default_location='.length).trim();
      } else if (line == 'can_unmount=1') {
        canUnmount = true;
      } else if (line == 'can_eject=1') {
        canEject = true;
      }
    }
    flush();

    // Volumes und ihre Mounts zusammenführen
    final out = <GioPlace>[];
    for (final m in mounts) {
      final v = volumes.where((v) => _strip(v.uri) == _strip(m.uri));
      out.add(
        GioPlace(
          name: v.isNotEmpty ? v.first.name : m.name,
          uri: m.uri,
          kind: v.isNotEmpty && v.first.kind != GioKind.other
              ? v.first.kind
              : m.kind,
          mounted: true,
          canUnmount: m.canUnmount,
          canEject: m.canEject || (v.isNotEmpty && v.first.canEject),
          provider: v.isNotEmpty ? v.first.provider : m.provider,
        ),
      );
    }
    for (final v in volumes) {
      if (out.any((o) => _strip(o.uri) == _strip(v.uri))) continue;
      out.add(v);
    }
    return out;
  }

  /// FUSE-Pfad eines GVfs-Orts (null ohne gvfsd-fuse).
  static Future<String?> localPath(String uri) async {
    try {
      final r = await _gio(['info', '-a', 'standard::name', uri]);
      final m = RegExp(
        r'^local path: (.+)$',
        multiLine: true,
      ).firstMatch('${r.stdout}');
      return m?.group(1)?.trim();
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _displayName(String uri) async {
    try {
      final r = await _gio(['info', '-a', 'standard::display-name', uri]);
      return RegExp(
        r'standard::display-name: (.+)$',
        multiLine: true,
      ).firstMatch('${r.stdout}')?.group(1)?.trim();
    } catch (_) {
      return null;
    }
  }

  /// URI zu einem FUSE-Pfad (für lesbare Brotkrumen).
  static Future<String?> uriOf(String local) async {
    try {
      final r = await _gio(['info', '-a', 'standard::name', local]);
      return RegExp(
        r'^uri: (.+)$',
        multiLine: true,
      ).firstMatch('${r.stdout}')?.group(1)?.trim();
    } catch (_) {
      return null;
    }
  }

  /// Hängt einen Ort ein (GNOME-Online-Konten melden sich selbst an).
  static Future<void> mount(String uri) async {
    final r = await _gio(['mount', uri]);
    final err = '${r.stderr}';
    if (r.exitCode != 0 &&
        !err.contains('already mounted') &&
        !err.contains('bereits eingehängt')) {
      throw FileSystemException(_err(err), uri);
    }
  }

  static Future<void> unmount(GioPlace pl) async {
    if (pl.canEject && pl.kind != GioKind.account) {
      final r = await _gio(['mount', '-e', pl.uri]);
      if (r.exitCode == 0) return;
    }
    await _must(['mount', '-u', pl.uri]);
  }

  // ------------------------------------------------------------- Dateien

  /// Listet einen Ordner über GIO. Hängt bei Bedarf automatisch ein.
  @override
  Future<List<Entry>> list(String uri) async {
    final args = [
      'list',
      '-u',
      '-l',
      '-a',
      'standard::display-name,standard::content-type,time::modified,standard::is-hidden',
      uri,
    ];
    var r = await _gio(args);
    if (r.exitCode != 0 && '${r.stderr}'.contains('not mounted')) {
      await mount(uri);
      r = await _gio(args);
    }
    if (r.exitCode != 0) {
      throw FileSystemException(_err('${r.stderr}'), uri);
    }
    final out = <Entry>[];
    for (final e in parseList('${r.stdout}')) {
      names[_strip(e.path)] = e.name;
      out.add(e);
    }
    // Anzeigenamen des Ordners selbst und seiner Eltern (für die Brotkrumen)
    var cur = _strip(uri);
    for (var i = 0; i < 6 && !names.containsKey(cur); i++) {
      final (_, segs) = _split(cur);
      if (segs.isEmpty) break;
      final n = await _displayName(cur);
      if (n == null) break;
      names[cur] = n;
      cur = _strip(parent(cur));
    }
    return out;
  }

  /// Zerlegt `gio list -u -l -a …` (öffentlich für Tests).
  static List<Entry> parseList(String text) {
    final out = <Entry>[];
    for (final line in text.split('\n')) {
      if (line.trim().isEmpty) continue;
      final cols = line.split('\t');
      if (cols.length < 3) continue;
      final uri = cols[0];
      final size = int.tryParse(cols[1]) ?? 0;
      final type = cols[2].replaceAll(RegExp(r'[()]'), '');
      final attrs = <String, String>{};
      if (cols.length > 3) {
        final rest = cols.sublist(3).join('\t');
        for (final part in rest.split(
          RegExp(r' (?=[a-z0-9-]+::[a-z0-9-]+=)'),
        )) {
          final i = part.indexOf('=');
          if (i > 0) attrs[part.substring(0, i)] = part.substring(i + 1);
        }
      }
      final secs = int.tryParse(attrs['time::modified'] ?? '');
      final name =
          attrs['standard::display-name'] ??
          Uri.decodeComponent(uri.split('/').last);
      if (attrs['standard::is-hidden'] == 'TRUE' && !name.startsWith('.')) {
        // versteckte Dateien ohne Punkt (Google) trotzdem kennzeichnen
      }
      out.add(
        Entry(
          uri,
          type == 'directory' || type == 'mountable',
          size,
          secs == null
              ? DateTime.fromMillisecondsSinceEpoch(0)
              : DateTime.fromMillisecondsSinceEpoch(secs * 1000),
          label: name,
          contentType: attrs['standard::content-type'],
        ),
      );
    }
    return out;
  }

  /// Wurzel („schema://konto“) und Pfadteile, ohne die Kodierung anzutasten.
  static (String, List<String>) _split(String uri) {
    final i = uri.indexOf('://');
    final rest = uri.substring(i + 3);
    final j = rest.indexOf('/');
    final root = j < 0 ? uri : uri.substring(0, i + 3 + j);
    final segs = j < 0
        ? <String>[]
        : rest.substring(j + 1).split('/').where((s) => s.isNotEmpty).toList();
    return (root, segs);
  }

  static String parent(String uri) {
    final (root, segs) = _split(uri);
    if (segs.isEmpty) return uri;
    return [root, ...segs.sublist(0, segs.length - 1)].join('/') +
        (segs.length == 1 ? '/' : '');
  }

  static String title(String uri) {
    final n = names[_strip(uri)];
    if (n != null) return n;
    final (_, segs) = _split(uri);
    if (segs.isEmpty) return rootName(uri);
    return Uri.decodeComponent(segs.last);
  }

  /// Anzeigename einer Wurzel (aus den Orten oder dem Host).
  static String rootName(String uri) {
    final n = names[_strip(uri)] ?? names[uri];
    if (n != null) return n;
    final (root, _) = _split(uri);
    final s = root.substring(0, root.indexOf('://'));
    final who = Uri.decodeComponent(root.substring(root.indexOf('://') + 3));
    return switch (s) {
      'google-drive' => 'Google Drive ($who)',
      'onedrive' => 'OneDrive ($who)',
      _ => who,
    };
  }

  /// Brotkrumen: (Beschriftung, URI).
  static List<(String, String)> crumbs(String uri) {
    final (root, segs) = _split(uri);
    final out = <(String, String)>[(rootName('$root/'), '$root/')];
    var cur = root;
    for (final s in segs) {
      cur = '$cur/$s';
      out.add((names[cur] ?? Uri.decodeComponent(s), cur));
    }
    return out;
  }

  /// Lädt eine Datei oder einen Ordner (rekursiv) in einen lokalen Ordner.
  @override
  Future<void> download(
    Entry e,
    String localDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  }) async {
    final target = p.join(localDir, e.name);
    if (e.isDir) {
      await Directory(target).create(recursive: true);
      for (final c in await list(e.path)) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        await download(c, target, onBytes: onBytes, cancelled: cancelled);
      }
      return;
    }
    await _must(['copy', e.path, target]);
    onBytes?.call(e.size, e.size);
  }

  /// Lädt eine lokale Datei oder einen Ordner (rekursiv) hoch.
  @override
  Future<void> upload(
    String local,
    String destDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  }) async {
    final name = p.basename(local);
    if (await FileSystemEntity.isDirectory(local)) {
      final created = await mkdir(destDir, name);
      await for (final c in Directory(local).list()) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        await upload(c.path, created, onBytes: onBytes, cancelled: cancelled);
      }
      return;
    }
    final len = await File(local).length();
    await _must([
      'copy',
      local,
      '${_strip(destDir)}/${Uri.encodeComponent(name)}',
    ]);
    onBytes?.call(len, len);
  }

  @override
  Future<String> mkdir(String parentUri, String name) async {
    final target = '${_strip(parentUri)}/${Uri.encodeComponent(name)}';
    await _must(['mkdir', target]);
    // Google Drive vergibt eine ID – neu einlesen, um die echte URI zu finden
    try {
      for (final e in await list(parentUri)) {
        if (e.name == name && e.isDir) return e.path;
      }
    } catch (_) {}
    return target;
  }

  /// Löscht: erst Papierkorb des Dienstes, sonst endgültig (rekursiv).
  @override
  Future<void> delete(String uri) async {
    final r = await _gio(['trash', uri]);
    if (r.exitCode == 0) return;
    await _remove(uri);
  }

  Future<void> _remove(String uri) async {
    final info = await _gio(['info', '-a', 'standard::type', uri]);
    if ('${info.stdout}'.contains('standard::type: 2')) {
      for (final c in await list(uri)) {
        await _remove(c.path);
      }
    }
    await _must(['remove', uri]);
  }

  @override
  Future<void> rename(String uri, String newName) async {
    await _must(['rename', uri, newName]);
  }
}
