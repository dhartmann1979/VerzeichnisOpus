/// Virtuelles Dateisystem: verbindet lokale Pfade, Netzwerk (network://,
/// smb://, sftp:// …) und Cloud (onedrive://, gdrive://) unter einer
/// gemeinsamen Oberfläche.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'cloud.dart';
import 'fs.dart';
import 'gio.dart';
import 'network.dart';
import 'recent.dart';
import 'remote.dart';

typedef Credentials = ({String user, String domain, String password});
typedef CredentialPrompt = Future<Credentials?> Function(
  String url,
  String? error,
);

class Vfs {
  static const network = 'network://';
  static const recent = 'recent://';

  static bool isRecent(String path) => path == recent;

  /// Wird von der Oberfläche gesetzt, um Anmeldedaten abzufragen.
  static CredentialPrompt? askCredentials;

  /// Einhängepunkte von Laufwerken → Anzeigename (für die Brotkrumen).
  static final Map<String, String> mountNames = {};

  /// Bereits eingehängte Netzwerkadressen → lokaler Pfad.
  static final Map<String, String> mounted = {};

  static bool isNetwork(String path) =>
      path == network || path.startsWith(network);

  /// Netzwerk- oder GVfs-Adresse, die erst eingehängt werden muss.
  static bool isRemoteUrl(String path) =>
      GioFs.isGioUri(path) &&
      !CloudService.isCloud(path) &&
      !GioFs.useUri(path);

  /// Ort ohne lokalen Pfad: Cloud-API oder GVfs-URI.
  static bool isUriFs(String path) => RemoteFs.isRemote(path);

  static bool isVirtual(String path) =>
      isNetwork(path) || isRecent(path) || isRemoteUrl(path) || isUriFs(path);

  /// Schemas, die eine Anmeldung kennen (Netzwerk). Alles andere (Handy,
  /// Kamera, Online-Konto, Archiv) hängt GVfs ohne Rückfrage ein.
  static const _loginSchemes = {
    'smb', 'sftp', 'ssh', 'ftp', 'ftps', 'dav', 'davs', 'nfs', 'afp', //
  };

  /// Liefert Einträge für virtuelle Orte, sonst null.
  static Future<List<Entry>?> list(String path) async {
    if (isNetwork(path)) {
      final r = NetworkService.instance.last;
      return [
        for (final h in r?.hosts ?? <NetHost>[])
          Entry(
            'smb://${h.address}',
            true,
            0,
            r!.time,
            kind: 'host:${h.kind.name}',
          ),
      ];
    }
    if (isRecent(path)) return RecentFiles.list();
    final remote = RemoteFs.of(path);
    if (remote != null) return remote.list(path);
    final u = Uri.tryParse(path);
    if (u != null &&
        u.scheme == 'smb' &&
        u.pathSegments.where((s) => s.isNotEmpty).isEmpty) {
      final shares = await NetworkService.listShares(u.host);
      return [
        for (final s in shares)
          s.startsWith('nfs:')
              ? Entry(
                  'nfs://${u.host}${s.substring(4)}',
                  true,
                  0,
                  DateTime.now(),
                  kind: 'share',
                )
              : Entry(
                  'smb://${u.host}/$s',
                  true,
                  0,
                  DateTime.now(),
                  kind: 'share',
                ),
      ];
    }
    return null;
  }

  /// Muss die Adresse erst eingehängt werden? (smb://host/freigabe, sftp:// …)
  static bool needsMount(String path) {
    if (!isRemoteUrl(path)) return false;
    final u = Uri.parse(path);
    if (u.scheme == 'smb') {
      return u.pathSegments.where((s) => s.isNotEmpty).isNotEmpty;
    }
    return true;
  }

  /// Hängt ein und liefert den lokalen Pfad. Fragt bei Bedarf nach Anmeldedaten.
  static Future<String> resolve(String url) async {
    final key = url.replaceAll(RegExp(r'/+$'), '');
    final known = mounted[key];
    if (known != null && await Directory(known).exists()) return known;
    final u = Uri.parse(url);
    if (!_loginSchemes.contains(u.scheme.toLowerCase())) {
      // Handy, Kamera, Archiv … : einfach einhängen
      await GioFs.mount(url);
      final local = await GioFs.localPath(url);
      if (local == null) {
        GioFs.markNoFuse(url); // ohne FUSE über GIO-URIs
        return url;
      }
      mounted[key] = local;
      return local;
    }
    String? user = u.userInfo.isNotEmpty
        ? Uri.decodeComponent(u.userInfo.split(':').first)
        : null;
    String? pass = u.userInfo.contains(':')
        ? Uri.decodeComponent(u.userInfo.split(':')[1])
        : null;
    String? domain;
    final clean = u.replace(userInfo: '').toString();
    Object? lastError;
    for (var attempt = 0; attempt < 4; attempt++) {
      // Erst anonym/Gast, dann mit Anmeldedaten
      if (attempt > 0 ||
          (u.scheme != 'smb' && u.scheme != 'nfs' && user == null)) {
        final c = await askCredentials?.call(
          clean,
          lastError == null ||
                  (attempt < 2 && (u.scheme == 'smb' || u.scheme == 'nfs'))
              ? null
              : '$lastError',
        );
        if (c == null) throw const FileSystemException('Abgebrochen');
        user = c.user;
        domain = c.domain;
        pass = c.password;
      }
      try {
        final local = await NetworkService.mount(
          u.scheme == 'ssh' ? clean.replaceFirst('ssh://', 'sftp://') : clean,
          user: user,
          domain: domain,
          password: pass,
        );
        mounted[key] = local;
        return local;
      } on FileSystemException catch (e) {
        if (e.message == 'mobile' || e.message.startsWith('unsupported')) {
          rethrow;
        }
        lastError = e;
      } on ProcessException catch (e) {
        lastError = e.message.isEmpty ? e : e.message;
      }
      if (askCredentials == null) break;
    }
    throw FileSystemException('$lastError', url);
  }

  static String parent(String path) {
    if (CloudService.isCloud(path)) return CloudService.parent(path);
    if (GioFs.useUri(path)) return GioFs.parent(path);
    if (isRemoteUrl(path)) {
      final u = Uri.parse(path);
      final segs = u.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segs.isEmpty) return network;
      return u
          .replace(pathSegments: segs.sublist(0, segs.length - 1))
          .toString();
    }
    if (isNetwork(path)) return path;
    if (isRecent(path)) return Fs.home();
    // gvfs-Netzwerkpfad: oberhalb der Freigabe → Rechner
    final g = RegExp(
      r'^/run/user/\d+/gvfs/smb-share:server=([^,]+),share=[^/]+$',
    ).firstMatch(path);
    if (g != null) return 'smb://${g.group(1)}';
    return p.dirname(path);
  }

  static String title(String path, String Function(String) t) {
    if (isNetwork(path)) return t('network');
    if (isRecent(path)) return t('recent');
    if (CloudService.isCloud(path)) {
      final d = CloudService.instance.displayPath(path);
      return d.split('/').last;
    }
    if (GioFs.useUri(path)) return GioFs.title(path);
    if (isRemoteUrl(path)) {
      final u = Uri.parse(path);
      final segs = u.pathSegments.where((s) => s.isNotEmpty);
      return segs.isEmpty ? hostLabel(u.host) : segs.last;
    }
    final g = RegExp(r'/gvfs/smb-share:server=([^,]+),share=([^/]+)$')
        .firstMatch(path);
    if (g != null) return '${g.group(2)} (${hostLabel(g.group(1)!)})';
    if (path == Fs.home()) return t('home');
    if (mountNames.containsKey(path)) return mountNames[path]!;
    final b = p.basename(path);
    return b.isEmpty ? path : b;
  }

  /// Teile für die Brotkrumen-Navigation: (Beschriftung, Pfad).
  static List<(String, String)> crumbs(String path, String Function(String) t) {
    final out = <(String, String)>[];
    if (isNetwork(path)) return [(t('network'), network)];
    if (isRecent(path)) return [(t('recent'), recent)];
    if (GioFs.useUri(path)) return GioFs.crumbs(path);
    if (CloudService.isCloud(path)) {
      final root = path
          .substring(0, path.length - CloudService.rel(path).length)
          .replaceAll(RegExp(r'/+$'), '');
      out.add((CloudService.instance.displayPath(root), root));
      var cur = root;
      for (final s in CloudService.rel(
        path,
      ).split('/').where((s) => s.isNotEmpty)) {
        cur = '$cur/$s';
        out.add((s, cur));
      }
      return out;
    }
    if (isRemoteUrl(path)) {
      final u = Uri.parse(path);
      out.add((t('network'), network));
      var cur = '${u.scheme}://${u.host}';
      out.add((hostLabel(u.host), cur));
      for (final s in u.pathSegments.where((s) => s.isNotEmpty)) {
        cur = '$cur/$s';
        out.add((s, cur));
      }
      return out;
    }
    // gvfs-Freigaben lesbar darstellen
    final g = RegExp(
      r'^(/run/user/\d+/gvfs/smb-share:server=([^,]+),share=([^/]+))(.*)$',
    ).firstMatch(path);
    if (g != null) {
      out.add((t('network'), network));
      out.add((hostLabel(g.group(2)!), 'smb://${g.group(2)}'));
      var cur = g.group(1)!;
      out.add((g.group(3)!, cur));
      for (final s in g.group(4)!.split('/').where((s) => s.isNotEmpty)) {
        cur = '$cur/$s';
        out.add((s, cur));
      }
      return out;
    }
    final home = Fs.home();
    String cur;
    Iterable<String> rest;
    String? mount;
    for (final m in mountNames.keys) {
      if ((path == m || p.isWithin(m, path)) &&
          (mount == null || m.length > mount.length)) {
        mount = m;
      }
    }
    if (mount != null && !(p.isWithin(mount, home) && p.isWithin(home, path))) {
      out.add((mountNames[mount]!, mount));
      cur = mount;
      rest = p.split(p.relative(path, from: mount)).where((s) => s != '.');
    } else if (path == home || p.isWithin(home, path)) {
      out.add((t('home'), home));
      cur = home;
      rest = p.split(p.relative(path, from: home)).where((s) => s != '.');
    } else {
      final root = p.rootPrefix(path);
      cur = root.isEmpty ? '/' : root;
      out.add((cur == '/' ? '/' : cur.replaceAll('\\', ''), cur));
      rest = p.split(path).skip(1);
    }
    for (final s in rest) {
      cur = p.join(cur, s);
      out.add((s, cur));
    }
    return out;
  }
}
