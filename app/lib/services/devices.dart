/// Laufwerke: lokale Platten, Wechseldatenträger, eingehängte Netzlaufwerke.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../i18n.dart' as i18n;
import 'fs.dart';
import 'gio.dart';
import 'network.dart' show hostLabel;
import 'system.dart';

enum DeviceKind {
  system,
  disk,
  removable,
  optical,
  phone,
  camera,
  archive,
  network,
  cloud,
}

class Device {
  Device({
    required this.name,
    required this.kind,
    this.mountPoint,
    this.devPath,
    this.total = 0,
    this.free = 0,
    this.fsType = '',
    this.canEject = false,
    this.canMount = false,
    this.gio,
    this.detail,
  });

  final String name;
  final DeviceKind kind;
  final String? mountPoint;
  final String? devPath;
  final int total;
  final int free;
  final String fsType;
  final bool canEject;
  final bool canMount;

  /// GVfs-Ort (Online-Konto, Handy, Kamera, Freigabe …), falls von dort.
  final GioPlace? gio;

  /// Zusatzzeile (z. B. das Konto bei Online-Konten).
  final String? detail;

  bool get mounted => mountPoint != null;
  double get usage => total <= 0 ? 0 : (total - free) / total;
}

class DeviceService {
  static Future<List<Device>> list() async {
    try {
      if (Platform.isLinux) return await _linux();
      if (Platform.isWindows) return await _windows();
      if (Platform.isMacOS) return await _mac();
      if (Platform.isAndroid) return await _android();
    } catch (_) {}
    return [];
  }

  // ------------------------------------------------------------------ Linux
  static Future<List<Device>> _linux() async {
    final out = <Device>[];
    final seen = <String>{};
    ProcessResult? r;
    try {
      r = await Process.run('lsblk', [
        '-J',
        '-b',
        '-o',
        'NAME,PATH,LABEL,SIZE,FSAVAIL,FSSIZE,MOUNTPOINT,RM,HOTPLUG,TRAN,TYPE,MODEL,FSTYPE',
      ]);
    } catch (_) {}
    if (r != null && r.exitCode == 0) {
      final j = jsonDecode(r.stdout as String) as Map<String, dynamic>;
      void walk(List list, {bool removable = false, String model = ''}) {
        for (final d in list.cast<Map>()) {
          final rm =
              removable ||
              d['rm'] == true ||
              d['rm'] == '1' ||
              d['hotplug'] == true ||
              d['hotplug'] == '1' ||
              d['tran'] == 'usb';
          final mdl = (d['model'] as String?)?.trim() ?? model;
          final type = d['type'] as String? ?? '';
          final fs = d['fstype'] as String? ?? '';
          final mp = d['mountpoint'] as String?;
          final children = d['children'] as List?;
          if (children != null) {
            walk(children, removable: rm, model: mdl);
          }
          if (type == 'loop' || fs.isEmpty || fs == 'swap') continue;
          if (fs == 'LVM2_member' || fs == 'crypto_LUKS') continue;
          if (mp != null &&
              (mp.startsWith('/boot') ||
                  mp.startsWith('/snap') ||
                  mp == '[SWAP]' ||
                  mp.startsWith('/var/') ||
                  mp.startsWith('/etc/'))) {
            continue;
          }
          // Interne, nicht eingehängte Partitionen (Recovery, EFI …) ausblenden
          if (mp == null && !rm) continue;
          final label = (d['label'] as String?)?.trim();
          final size = _int(d['fssize']) ?? _int(d['size']) ?? 0;
          final free = _int(d['fsavail']) ?? 0;
          final isRoot = mp == '/';
          final name = isRoot
              ? 'System'
              : (label?.isNotEmpty == true
                    ? label!
                    : (mdl.isNotEmpty
                          ? '$mdl (${Fs.fmtSize(size)})'
                          : '${Fs.fmtSize(size)} ${t('volume')}'));
          if (mp != null) seen.add(mp);
          out.add(
            Device(
              name: name,
              kind: isRoot
                  ? DeviceKind.system
                  : type == 'rom'
                  ? DeviceKind.optical
                  : rm
                  ? DeviceKind.removable
                  : DeviceKind.disk,
              mountPoint: mp,
              devPath: d['path'] as String? ?? '/dev/${d['name']}',
              total: size,
              free: free,
              fsType: fs,
              canEject: rm,
              canMount: mp == null,
            ),
          );
        }
      }

      walk((j['blockdevices'] as List?) ?? []);
    }
    // Was lsblk nicht sieht (z. B. in Containern): /media und /run/media
    final user = Platform.environment['USER'] ?? '';
    for (final base in ['/media/$user', '/run/media/$user', '/media']) {
      try {
        await for (final e in Directory(base).list()) {
          if (e is! Directory || seen.contains(e.path)) continue;
          if (base == '/media' && e.path == '/media/$user') continue;
          seen.add(e.path);
          final u = await SystemService.diskUsage(e.path);
          out.add(
            Device(
              name: p.basename(e.path),
              kind: DeviceKind.removable,
              mountPoint: e.path,
              total: u?.$1 ?? 0,
              free: u?.$2 ?? 0,
              canEject: true,
            ),
          );
        }
      } catch (_) {}
    }
    if (!out.any((d) => d.kind == DeviceKind.system)) {
      final u = await SystemService.diskUsage('/');
      out.insert(
        0,
        Device(
          name: 'System',
          kind: DeviceKind.system,
          mountPoint: '/',
          total: u?.$1 ?? 0,
          free: u?.$2 ?? 0,
        ),
      );
    }
    out.addAll(await _gvfs());
    out.sort((a, b) => a.kind.index.compareTo(b.kind.index));
    return out;
  }

  /// GVfs-Orte: GNOME-Online-Konten, Handys, Kameras, Freigaben, Archive –
  /// eingehängt oder nicht (wie in der Seitenleiste von GNOME Files).
  static Future<List<Device>> _gvfs() async {
    final places = await GioFs.places();
    if (places.isNotEmpty) {
      return [
        for (final pl in places)
          Device(
            name: switch (pl.scheme) {
              'google-drive' => 'Google Drive',
              'onedrive' => 'OneDrive',
              _ => pl.name,
            },
            detail: pl.scheme == 'google-drive' || pl.scheme == 'onedrive'
                ? pl.name
                : null,
            kind: switch (pl.kind) {
              GioKind.account => DeviceKind.cloud,
              GioKind.phone => DeviceKind.phone,
              GioKind.camera => DeviceKind.camera,
              GioKind.archive => DeviceKind.archive,
              GioKind.network || GioKind.other => DeviceKind.network,
            },
            mountPoint: pl.mounted ? pl.openPath : null,
            canEject: pl.mounted && (pl.canUnmount || pl.canEject),
            canMount: !pl.mounted,
            fsType: pl.scheme,
            gio: pl,
          ),
      ];
    }
    // Ohne „gio“: eingehängte Orte direkt aus dem FUSE-Verzeichnis
    final out = <Device>[];
    final uid = await _uid();
    if (uid == null) return out;
    final dir = Directory('/run/user/$uid/gvfs');
    try {
      await for (final e in dir.list()) {
        final n = p.basename(e.path);
        final g = parseGvfsName(n);
        final cloud = g.scheme == 'google-drive' || g.scheme == 'onedrive';
        out.add(
          Device(
            name: g.label,
            kind: cloud
                ? DeviceKind.cloud
                : g.scheme == 'mtp' || g.scheme == 'afc'
                ? DeviceKind.phone
                : g.scheme == 'gphoto2'
                ? DeviceKind.camera
                : DeviceKind.network,
            mountPoint: e.path,
            canEject: true,
          ),
        );
      }
    } catch (_) {}
    return out;
  }

  static int? _cachedUid;
  static Future<int?> _uid() async {
    if (_cachedUid != null) return _cachedUid;
    try {
      final r = await Process.run('id', ['-u']);
      _cachedUid = int.tryParse((r.stdout as String).trim());
    } catch (_) {}
    return _cachedUid;
  }

  static Future<String?> gvfsRoot() async {
    final uid = await _uid();
    return uid == null ? null : '/run/user/$uid/gvfs';
  }

  /// „smb-share:server=nas,share=daten“ → („smb-share“, {server: nas, …})
  static ({String scheme, Map<String, String> args, String label})
  parseGvfsName(String n) {
    final i = n.indexOf(':');
    final scheme = i < 0 ? n : n.substring(0, i);
    final args = <String, String>{};
    if (i >= 0) {
      for (final kv in n.substring(i + 1).split(',')) {
        final j = kv.indexOf('=');
        if (j > 0) {
          args[kv.substring(0, j)] = Uri.decodeComponent(kv.substring(j + 1));
        }
      }
    }
    final host = args['server'] ?? args['host'] ?? '';
    String label;
    switch (scheme) {
      case 'smb-share':
        label = '${args['share']} auf ${hostLabel(host)}';
      case 'sftp':
        label = 'SFTP: ${args['user'] != null ? '${args['user']}@' : ''}$host';
      case 'ftp':
        label = 'FTP: $host';
      case 'dav':
      case 'davs':
        label = 'WebDAV: $host';
      case 'google-drive':
        label = 'Google Drive (${args['user'] ?? host})';
      case 'onedrive':
        label = 'OneDrive (${args['user'] ?? host})';
      case 'nfs':
        label = 'NFS: $host';
      default:
        label = '$scheme $host';
    }
    return (scheme: scheme, args: args, label: label);
  }

  // ---------------------------------------------------------------- Windows
  static Future<List<Device>> _windows() async {
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      'Get-CimInstance Win32_LogicalDisk | Select-Object DeviceID,VolumeName,Size,FreeSpace,DriveType,ProviderName,FileSystem | ConvertTo-Json',
    ]);
    if (r.exitCode != 0) return _fallback();
    var data = jsonDecode(r.stdout as String);
    if (data is Map) data = [data];
    final sysDrive = Platform.environment['SystemDrive'] ?? 'C:';
    final out = <Device>[];
    for (final d in (data as List).cast<Map>()) {
      final id = d['DeviceID'] as String;
      final type = d['DriveType'] as int? ?? 3;
      final label = (d['VolumeName'] as String?) ?? '';
      final provider = d['ProviderName'] as String?;
      out.add(
        Device(
          name: id == sysDrive
              ? 'System ($id)'
              : type == 4 && provider != null
              ? '$provider ($id)'
              : label.isEmpty
              ? '${type == 2 ? t('removable') : t('volume')} ($id)'
              : '$label ($id)',
          kind: id == sysDrive
              ? DeviceKind.system
              : switch (type) {
                  2 => DeviceKind.removable,
                  4 => DeviceKind.network,
                  5 => DeviceKind.optical,
                  _ => DeviceKind.disk,
                },
          mountPoint: '$id\\',
          total: _int(d['Size']) ?? 0,
          free: _int(d['FreeSpace']) ?? 0,
          fsType: d['FileSystem'] as String? ?? '',
          canEject: type == 2 || type == 5 || type == 4,
        ),
      );
    }
    out.sort((a, b) => a.kind.index.compareTo(b.kind.index));
    return out;
  }

  // ------------------------------------------------------------------ macOS
  static Future<List<Device>> _mac() async {
    final out = <Device>[];
    final u = await SystemService.diskUsage('/');
    out.add(
      Device(
        name: 'Macintosh HD',
        kind: DeviceKind.system,
        mountPoint: '/',
        total: u?.$1 ?? 0,
        free: u?.$2 ?? 0,
      ),
    );
    await for (final e in Directory('/Volumes').list()) {
      if (e is Link) continue; // Verweis auf das Systemlaufwerk
      final u = await SystemService.diskUsage(e.path);
      final info = await Process.run('diskutil', ['info', e.path]);
      final s = '${info.stdout}';
      final removable =
          s.contains('Removable Media:          Removable') ||
          s.contains('Protocol:                 USB');
      final network = !s.contains('Device Node');
      out.add(
        Device(
          name: p.basename(e.path),
          kind: network
              ? DeviceKind.network
              : removable
              ? DeviceKind.removable
              : DeviceKind.disk,
          mountPoint: e.path,
          total: u?.$1 ?? 0,
          free: u?.$2 ?? 0,
          canEject: true,
        ),
      );
    }
    return out;
  }

  // ---------------------------------------------------------------- Android
  static Future<List<Device>> _android() async {
    final out = <Device>[];
    if (await Directory('/storage/emulated/0').exists()) {
      out.add(
        Device(
          name: t('internal'),
          kind: DeviceKind.phone,
          mountPoint: '/storage/emulated/0',
        ),
      );
    }
    try {
      await for (final e in Directory('/storage').list()) {
        final n = p.basename(e.path);
        if (n == 'emulated' || n == 'self') continue;
        out.add(
          Device(
            name: 'SD/USB $n',
            kind: DeviceKind.removable,
            mountPoint: e.path,
          ),
        );
      }
    } catch (_) {}
    return out;
  }

  static Future<List<Device>> _fallback() async => [
    for (final (label, path) in await Fs.places((k) => k))
      Device(name: label, kind: DeviceKind.disk, mountPoint: path),
  ];

  // ------------------------------------------------------- Ein-/Aushängen

  static Future<String?> mount(Device d) async {
    final g = d.gio;
    if (g != null) {
      await GioFs.mount(g.uri);
      if (GioFs.useUri(g.uri)) return g.uri;
      final local = await GioFs.localPath(g.uri);
      if (local == null) {
        GioFs.markNoFuse(g.uri);
        return g.uri;
      }
      return local;
    }
    if (Platform.isLinux && d.devPath != null) {
      final r = await Process.run('udisksctl', [
        'mount',
        '-b',
        d.devPath!,
        '--no-user-interaction',
      ]);
      if (r.exitCode != 0) {
        final r2 = await Process.run('udisksctl', ['mount', '-b', d.devPath!]);
        if (r2.exitCode != 0) {
          throw ProcessException('udisksctl', [], '${r2.stderr}');
        }
        return _mountedAt('${r2.stdout}');
      }
      return _mountedAt('${r.stdout}');
    }
    return d.mountPoint;
  }

  static String? _mountedAt(String s) =>
      RegExp(r' at (.+?)\.?$', multiLine: true).firstMatch(s.trim())?.group(1);

  static Future<void> eject(Device d) async {
    final mp = d.mountPoint;
    if (d.gio != null) {
      await GioFs.unmount(d.gio!);
      return;
    }
    if (Platform.isLinux) {
      if (d.kind == DeviceKind.network || d.kind == DeviceKind.cloud) {
        await _must('gio', ['mount', '-u', mp!]);
        return;
      }
      if (mp != null && await _ok('gio', ['mount', '-e', mp])) return;
      if (d.devPath != null) {
        if (mp != null) await _must('udisksctl', ['unmount', '-b', d.devPath!]);
        await _ok('udisksctl', ['power-off', '-b', d.devPath!]);
      }
    } else if (Platform.isWindows) {
      final drive = mp!.substring(0, 2);
      if (d.kind == DeviceKind.network) {
        await _must('net', ['use', drive, '/delete', '/y']);
      } else {
        await _must('powershell', [
          '-NoProfile',
          '-Command',
          '(New-Object -comObject Shell.Application).Namespace(17).ParseName("$drive").InvokeVerb("Eject")',
        ]);
      }
    } else if (Platform.isMacOS) {
      await _must('diskutil', ['eject', mp!]);
    }
  }

  static Future<bool> _ok(String exe, List<String> args) async {
    try {
      return (await Process.run(exe, args)).exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _must(String exe, List<String> args) async {
    final r = await Process.run(exe, args);
    if (r.exitCode != 0) {
      throw ProcessException(exe, args, '${r.stderr}'.trim(), r.exitCode);
    }
  }

  static int? _int(Object? v) => v is int
      ? v
      : (v is String ? int.tryParse(v) : (v is num ? v.toInt() : null));

  static String t(String k) => i18n.t(k);
}
