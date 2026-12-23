/// Netzwerk-Scanner: findet NAS-Systeme, Windows-Rechner (Arbeitsgruppen),
/// Domänencontroller, Drucker und weitere Geräte im lokalen Netz und hängt
/// Freigaben (SMB, SFTP, FTP, WebDAV, NFS) ein.
///
/// Verfahren:
///  * TCP-Portscan des eigenen /24-Netzes (445, 139, 548, 2049, 22, 21, 80 …)
///  * NetBIOS-Statusabfrage (UDP 137) → Rechnername, Arbeitsgruppe/Domäne,
///    Domänencontroller (Suffix 0x1C), MAC-Adresse
///  * mDNS/Bonjour (_smb, _afpovertcp, _nfs, _sftp-ssh, _webdav, _device-info)
///  * Reverse-DNS
///  * Domänenerkennung (USERDNSDOMAIN, realm, resolv.conf) + DNS-SRV
///    `_ldap._tcp.dc._msdcs.<domäne>`
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:path/path.dart' as p;

import 'devices.dart';
import 'gio.dart';

enum HostKind {
  nas,
  domainController,
  windows,
  mac,
  linux,
  printer,
  router,
  media,
  unknown,
}

enum NetService {
  smb,
  afp,
  nfs,
  sftp,
  ftp,
  http,
  https,
  webdav,
  rdp,
  printer,
  dsm,
}

class NetHost {
  NetHost(this.ip);
  final String ip;
  String? dnsName;
  String? netbiosName;
  String? mdnsName;
  String? group; // Arbeitsgruppe oder Domäne (NetBIOS)
  bool isDc = false;
  bool isMasterBrowser = false;
  String? model;
  String? mac;
  final Set<int> ports = {};
  final Set<NetService> services = {};
  HostKind kind = HostKind.unknown;

  String get name =>
      netbiosName ??
      mdnsName?.replaceAll(RegExp(r'\.local\.?$'), '') ??
      dnsName?.split('.').first ??
      ip;

  /// Adresse für Verbindungen: DNS-/mDNS-Name oder IP (NetBIOS-Namen sind
  /// außerhalb von Windows nicht überall auflösbar).
  String get address =>
      (mdnsName ?? dnsName ?? ip).replaceAll(RegExp(r'\.$'), '');

  bool get hasFiles =>
      services.contains(NetService.smb) ||
      services.contains(NetService.afp) ||
      services.contains(NetService.nfs) ||
      services.contains(NetService.sftp) ||
      services.contains(NetService.ftp) ||
      services.contains(NetService.webdav);

  Map<String, dynamic> toJson() => {
    'ip': ip,
    'name': name,
    'group': group,
    'kind': kind.name,
    'dc': isDc,
    'model': model,
    'services': services.map((s) => s.name).toList(),
  };
}

/// Anzeigename für eine Adresse (IP → NetBIOS-/DNS-Name aus dem letzten Scan).
String hostLabel(String host) {
  final r = NetworkService.instance.last;
  if (r == null) return host;
  for (final h in r.hosts) {
    if (h.ip == host || h.address == host) return h.name;
  }
  return host;
}

class ScanResult {
  ScanResult(this.hosts, {this.domain, this.domainControllers = const []});
  final List<NetHost> hosts;
  final String? domain;
  final List<String> domainControllers;
  final DateTime time = DateTime.now();

  /// Gruppierung für die Anzeige: Domäne, Arbeitsgruppen, NAS, Rest.
  Map<String, List<NetHost>> grouped(
    String Function(String, [Map<String, Object?>]) t,
  ) {
    final out = <String, List<NetHost>>{};
    for (final h in hosts) {
      String key;
      if (domain != null &&
          (h.isDc ||
              (h.group != null &&
                  domain!.toUpperCase().startsWith(h.group!.toUpperCase())) ||
              (h.dnsName?.toLowerCase().endsWith(domain!.toLowerCase()) ??
                  false))) {
        key = t('netDomain', {'name': domain!.toUpperCase()});
      } else if (h.kind == HostKind.nas) {
        key = t('netNas');
      } else if (h.group != null) {
        key = t('netWorkgroup', {'name': h.group});
      } else if (h.kind == HostKind.printer) {
        key = t('netPrinters');
      } else {
        key = t('netOther');
      }
      (out[key] ??= []).add(h);
    }
    return out;
  }
}

class NetworkService extends ChangeNotifier {
  NetworkService._();
  static final NetworkService instance = NetworkService._();

  ScanResult? last;
  bool scanning = false;
  double progress = 0;
  String status = '';

  static const ports = <int, NetService?>{
    445: NetService.smb,
    139: NetService.smb,
    548: NetService.afp,
    2049: NetService.nfs,
    22: NetService.sftp,
    21: NetService.ftp,
    80: NetService.http,
    443: NetService.https,
    5000: NetService.dsm,
    5001: NetService.dsm,
    8080: NetService.http,
    3389: NetService.rdp,
    631: NetService.printer,
    9100: NetService.printer,
    88: null, // Kerberos → Domänencontroller
    389: null, // LDAP
    53: null,
  };

  /// Eigene private IPv4-Adressen → zu scannende /24-Netze.
  static Future<List<String>> localNets() async {
    final nets = <String>{};
    final override = Platform.environment['VO_SCAN_NETS'];
    if (override != null) return override.split(',');
    for (final nic in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      for (final a in nic.addresses) {
        final b = a.rawAddress;
        final private =
            b[0] == 10 ||
            (b[0] == 172 && b[1] >= 16 && b[1] < 32) ||
            (b[0] == 192 && b[1] == 168);
        if (!private) continue;
        nets.add('${b[0]}.${b[1]}.${b[2]}');
      }
    }
    return nets.toList();
  }

  Future<ScanResult> scan() async {
    if (scanning) return last ?? ScanResult([]);
    scanning = true;
    progress = 0;
    status = 'start';
    notifyListeners();
    final hosts = <String, NetHost>{};
    NetHost host(String ip) => hosts[ip] ??= NetHost(ip);
    try {
      final nets = await localNets();
      final own = <String>{
        for (final nic in await NetworkInterface.list(
          type: InternetAddressType.IPv4,
        ))
          for (final a in nic.addresses) a.address,
      };
      final ips = [
        for (final n in nets)
          for (var i = 1; i < 255; i++) '$n.$i',
      ]..removeWhere(own.contains);

      // NetBIOS und mDNS laufen parallel zum Portscan
      status = 'netbios';
      notifyListeners();
      final nb = _netbiosScan(ips);
      final md = _mdnsScan();

      status = 'ports';
      notifyListeners();
      final jobs = <(String, int)>[
        for (final ip in ips)
          for (final port in ports.keys) (ip, port),
      ];
      var done = 0;
      final alive = <String>{};
      Future<void> worker(Iterator<(String, int)> it) async {
        while (true) {
          (String, int) job;
          // Iterator ist nicht threadsicher, aber Dart ist single-threaded
          if (!it.moveNext()) return;
          job = it.current;
          final (ip, port) = job;
          try {
            final s = await Socket.connect(
              ip,
              port,
              timeout: const Duration(milliseconds: 450),
            );
            s.destroy();
            host(ip).ports.add(port);
            alive.add(ip);
          } on SocketException catch (e) {
            // „Connection refused“ heißt: Rechner lebt, Port ist zu
            final code = e.osError?.errorCode;
            if (code == 111 || code == 61 || code == 10061) alive.add(ip);
          } catch (_) {}
          done++;
          if (done % 64 == 0) {
            progress = done / jobs.length * 0.85;
            notifyListeners();
          }
        }
      }

      final it = jobs.iterator;
      await Future.wait([for (var i = 0; i < 160; i++) worker(it)]);

      for (final r in await nb) {
        final h = host(r.ip);
        alive.add(r.ip);
        h.netbiosName = r.name;
        h.group = r.group;
        h.isDc = h.isDc || r.isDc;
        h.isMasterBrowser = r.isMaster;
        h.mac = r.mac;
        if (r.fileServer) h.services.add(NetService.smb);
      }
      for (final r in await md) {
        final h = host(r.ip);
        alive.add(r.ip);
        h.mdnsName ??= r.host;
        h.services.addAll(r.services);
        h.model ??= r.model;
      }
      hosts.removeWhere((ip, h) => !alive.contains(ip));

      status = 'dns';
      progress = 0.9;
      notifyListeners();
      await Future.wait([
        for (final h in hosts.values)
          InternetAddress(h.ip)
              .reverse()
              .timeout(const Duration(seconds: 2))
              .then((a) {
                if (a.host != h.ip) h.dnsName = a.host;
              })
              .catchError((_) {}),
      ]);

      status = 'domain';
      notifyListeners();
      for (final h in hosts.values) {
        if (h.ports.contains(88) && h.ports.contains(389)) h.isDc = true;
      }
      final domain = await detectDomain(hosts.values);
      final dcs = <String>[];
      if (domain != null) {
        for (final target in await srvLookup('_ldap._tcp.dc._msdcs.$domain')) {
          dcs.add(target);
          try {
            final addrs = await InternetAddress.lookup(target);
            for (final a in addrs) {
              final h = host(a.address);
              h.isDc = true;
              h.dnsName ??= target;
            }
          } catch (_) {}
        }
      }
      for (final h in hosts.values) {
        for (final port in h.ports) {
          final s = ports[port];
          if (s != null) h.services.add(s);
        }
        if (h.ports.contains(88) && h.ports.contains(389)) h.isDc = true;
        h.kind = classify(h);
      }
      final list = hosts.values.toList()
        ..sort((a, b) {
          final k = a.kind.index.compareTo(b.kind.index);
          return k != 0 ? k : _ipKey(a.ip).compareTo(_ipKey(b.ip));
        });
      last = ScanResult(list, domain: domain, domainControllers: dcs);
    } finally {
      scanning = false;
      progress = 1;
      status = 'done';
      notifyListeners();
    }
    return last!;
  }

  static int _ipKey(String ip) =>
      ip.split('.').fold(0, (a, b) => a * 256 + (int.tryParse(b) ?? 0));

  static HostKind classify(NetHost h) {
    final s = h.services;
    final m = (h.model ?? '').toLowerCase();
    if (h.isDc) return HostKind.domainController;
    if (s.contains(NetService.dsm) ||
        RegExp(
          r'synology|qnap|ds\d|rs\d|ts-\d|truenas|unraid|nas|asustor|terramaster|wd ?my ?cloud|readynas',
        ).hasMatch('$m ${h.name.toLowerCase()}') ||
        s.contains(NetService.afp) &&
            s.contains(NetService.smb) &&
            !m.contains('mac') ||
        s.contains(NetService.nfs) && s.contains(NetService.smb)) {
      return HostKind.nas;
    }
    if (s.contains(NetService.printer) && !s.contains(NetService.smb)) {
      return HostKind.printer;
    }
    if (m.contains('mac') || m.contains('imac')) return HostKind.mac;
    if (s.contains(NetService.rdp) ||
        (s.contains(NetService.smb) &&
            h.netbiosName != null &&
            !s.contains(NetService.sftp))) {
      return HostKind.windows;
    }
    if (s.contains(NetService.sftp) || s.contains(NetService.smb)) {
      return HostKind.linux;
    }
    if (h.ip.endsWith('.1') &&
        (s.contains(NetService.http) || s.contains(NetService.https))) {
      return HostKind.router;
    }
    if (m.contains('tv') || m.contains('sonos') || m.contains('airport')) {
      return HostKind.media;
    }
    return HostKind.unknown;
  }

  // ---------------------------------------------------------------- NetBIOS

  /// NBSTAT-Anfrage an alle Adressen, Antworten 2 s lang einsammeln.
  static Future<List<NbResult>> _netbiosScan(List<String> ips) async {
    final out = <NbResult>[];
    RawDatagramSocket sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    } catch (_) {
      return out;
    }
    final q = _nbstatQuery();
    final sub = sock.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d == null) return;
      final r = parseNbstat(d.data, d.address.address);
      if (r != null) out.add(r);
    });
    for (final ip in ips) {
      try {
        sock.send(q, InternetAddress(ip), 137);
      } catch (_) {}
      if (ips.length > 64) {
        await Future<void>.delayed(const Duration(microseconds: 300));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    await sub.cancel();
    sock.close();
    return out;
  }

  static Uint8List _nbstatQuery() {
    final b = BytesBuilder();
    b.add([
      0x13,
      0x37,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
      0x00,
    ]);
    // Name „*“ + 15 Nullbytes, „First-Level-Encoding“
    final name = [0x2a, ...List.filled(15, 0)];
    b.addByte(32);
    for (final c in name) {
      b.addByte(0x41 + (c >> 4));
      b.addByte(0x41 + (c & 0x0f));
    }
    b.addByte(0);
    b.add([0x00, 0x21, 0x00, 0x01]); // NBSTAT, IN
    return b.toBytes();
  }

  @visibleForTesting
  static NbResult? parseNbstat(Uint8List d, String ip) {
    try {
      // Kopf (12) + Name (34) + Typ/Klasse/TTL (8) + Länge (2)
      var o = 12;
      if (d[o] == 0xc0) {
        o += 2;
      } else {
        while (d[o] != 0) {
          o += d[o] + 1;
        }
        o++;
      }
      o += 10;
      final count = d[o++];
      String? name, group;
      var isDc = false, isMaster = false, fileServer = false;
      for (var i = 0; i < count; i++) {
        final raw = String.fromCharCodes(d.sublist(o, o + 15)).trimRight();
        final suffix = d[o + 15];
        final flags = (d[o + 16] << 8) | d[o + 17];
        final isGroup = flags & 0x8000 != 0;
        o += 18;
        if (!isGroup && suffix == 0x00) name ??= raw;
        if (!isGroup && suffix == 0x20) fileServer = true;
        if (isGroup && suffix == 0x00) group ??= raw;
        if (isGroup && suffix == 0x1c) {
          isDc = true;
          group = raw;
        }
        if (suffix == 0x1b) isMaster = true;
        if (isGroup && suffix == 0x1d) isMaster = true;
      }
      String? mac;
      if (o + 6 <= d.length) {
        final m = d.sublist(o, o + 6);
        if (m.any((x) => x != 0)) {
          mac = m.map((x) => x.toRadixString(16).padLeft(2, '0')).join(':');
        }
      }
      if (name == null) return null;
      return NbResult(ip, name, group, isDc, isMaster, fileServer, mac);
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------------- mDNS

  static const _mdnsTypes = <String, NetService?>{
    '_smb._tcp.local': NetService.smb,
    '_afpovertcp._tcp.local': NetService.afp,
    '_nfs._tcp.local': NetService.nfs,
    '_sftp-ssh._tcp.local': NetService.sftp,
    '_ssh._tcp.local': NetService.sftp,
    '_ftp._tcp.local': NetService.ftp,
    '_webdav._tcp.local': NetService.webdav,
    '_webdavs._tcp.local': NetService.webdav,
    '_ipp._tcp.local': NetService.printer,
    '_device-info._tcp.local': null,
  };

  static Future<List<_MdnsResult>> _mdnsScan() async {
    final out = <String, _MdnsResult>{};
    final client = MDnsClient();
    try {
      await client.start().timeout(const Duration(seconds: 2));
    } catch (_) {
      return [];
    }
    try {
      final hostOf = <String, String>{}; // Instanz → Host
      final models = <String, String>{}; // Instanz → Modell
      await Future.wait([
        for (final entry in _mdnsTypes.entries)
          () async {
            await for (final ptr in client.lookup<PtrResourceRecord>(
              ResourceRecordQuery.serverPointer(entry.key),
              timeout: const Duration(seconds: 3),
            )) {
              final inst = ptr.domainName;
              if (entry.value == null) {
                await for (final txt in client.lookup<TxtResourceRecord>(
                  ResourceRecordQuery.text(inst),
                  timeout: const Duration(seconds: 1),
                )) {
                  final m = RegExp(r'model=([^\n]+)').firstMatch(txt.text);
                  if (m != null) {
                    models[inst.split('.').first.toLowerCase()] = m.group(1)!;
                  }
                }
                continue;
              }
              await for (final srv in client.lookup<SrvResourceRecord>(
                ResourceRecordQuery.service(inst),
                timeout: const Duration(seconds: 1),
              )) {
                hostOf[inst] = srv.target;
                await for (final a in client.lookup<IPAddressResourceRecord>(
                  ResourceRecordQuery.addressIPv4(srv.target),
                  timeout: const Duration(seconds: 1),
                )) {
                  final r = out[a.address.address] ??= _MdnsResult(
                    a.address.address,
                    srv.target,
                  );
                  r.services.add(entry.value!);
                  r.instance = inst.split('.').first.toLowerCase();
                }
              }
            }
          }(),
      ]);
      for (final r in out.values) {
        r.model =
            models[r.instance] ?? models[r.host.split('.').first.toLowerCase()];
      }
    } catch (_) {
      // mDNS ist optional
    } finally {
      client.stop();
    }
    return out.values.toList();
  }

  // ---------------------------------------------------------------- Domäne

  static Future<String?> detectDomain([
    Iterable<NetHost> hosts = const [],
  ]) async {
    final env = Platform.environment;
    final fromEnv = env['VO_DOMAIN'] ?? env['USERDNSDOMAIN'];
    if (fromEnv != null && fromEnv.contains('.')) return fromEnv.toLowerCase();
    if (Platform.isLinux || Platform.isMacOS) {
      try {
        final r = await Process.run('realm', ['list', '--name-only']);
        final s = '${r.stdout}'.trim();
        if (r.exitCode == 0 && s.isNotEmpty) return s.split('\n').first;
      } catch (_) {}
      try {
        for (final line in await File('/etc/resolv.conf').readAsLines()) {
          final m = RegExp(r'^(search|domain)\s+(\S+)').firstMatch(line);
          final d = m?.group(2);
          if (d != null &&
              d != 'local' &&
              d != '.' &&
              d.contains('.') &&
              !d.endsWith('.internal') &&
              !d.contains('docker')) {
            // nur, wenn es einen DC gibt
            if ((await srvLookup('_ldap._tcp.dc._msdcs.$d')).isNotEmpty) {
              return d;
            }
          }
        }
      } catch (_) {}
    }
    // Ein NetBIOS-Gruppenname mit 0x1C-Eintrag ist eine Domäne
    for (final h in hosts) {
      if (h.isDc && h.group != null) {
        final dns = h.dnsName;
        if (dns != null && dns.contains('.')) {
          return dns
              .substring(dns.indexOf('.') + 1)
              .replaceAll(RegExp(r'\.$'), '');
        }
        return h.group!.toLowerCase();
      }
    }
    return null;
  }

  /// DNS-SRV-Abfrage (eigener Mini-Resolver, da dart:io keine SRV kennt).
  static Future<List<String>> srvLookup(String name) async {
    if (Platform.isWindows) {
      try {
        final r = await Process.run('nslookup', ['-type=SRV', name]);
        return RegExp(r'svr hostname\s*=\s*(\S+)')
            .allMatches('${r.stdout}')
            .map((m) => m.group(1)!)
            .toList();
      } catch (_) {
        return [];
      }
    }
    String? ns;
    try {
      for (final line in await File('/etc/resolv.conf').readAsLines()) {
        final m = RegExp(r'^nameserver\s+(\d+\.\d+\.\d+\.\d+)')
            .firstMatch(line);
        if (m != null) {
          ns = m.group(1);
          break;
        }
      }
    } catch (_) {}
    if (ns == null) return [];
    final sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final c = Completer<List<String>>();
    final b = BytesBuilder()
      ..add([0x42, 0x42, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0]);
    for (final label in name.split('.')) {
      b.addByte(label.length);
      b.add(utf8.encode(label));
    }
    b.add([0, 0, 33, 0, 1]);
    final sub = sock.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d != null && !c.isCompleted) c.complete(parseSrv(d.data));
    });
    sock.send(b.toBytes(), InternetAddress(ns), 53);
    final res = await c.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => <String>[],
    );
    await sub.cancel();
    sock.close();
    return res;
  }

  @visibleForTesting
  static List<String> parseSrv(Uint8List d) {
    final out = <String>[];
    try {
      final qd = (d[4] << 8) | d[5], an = (d[6] << 8) | d[7];
      var o = 12;
      (String, int) readName(int off) {
        final parts = <String>[];
        var jumped = false, end = off;
        var guard = 0;
        while (d[off] != 0 && guard++ < 64) {
          if (d[off] & 0xc0 == 0xc0) {
            if (!jumped) end = off + 2;
            off = ((d[off] & 0x3f) << 8) | d[off + 1];
            jumped = true;
            continue;
          }
          final len = d[off];
          parts.add(String.fromCharCodes(d.sublist(off + 1, off + 1 + len)));
          off += len + 1;
        }
        return (parts.join('.'), jumped ? end : off + 1);
      }

      for (var i = 0; i < qd; i++) {
        o = readName(o).$2 + 4;
      }
      for (var i = 0; i < an; i++) {
        o = readName(o).$2;
        final type = (d[o] << 8) | d[o + 1];
        final len = (d[o + 8] << 8) | d[o + 9];
        o += 10;
        if (type == 33) out.add(readName(o + 6).$1);
        o += len;
      }
    } catch (_) {}
    return out;
  }

  // -------------------------------------------------------------- Freigaben

  /// Listet die Freigaben eines Rechners.
  static Future<List<String>> listShares(String host) async {
    final shares = <String>{};
    Future<String?> run(String exe, List<String> args) async {
      try {
        final r = await Process.run(
          exe,
          args,
        ).timeout(const Duration(seconds: 15));
        return r.exitCode == 0 ? '${r.stdout}' : null;
      } catch (_) {
        return null;
      }
    }

    if (Platform.isWindows) {
      final s = await run('net', ['view', '\\\\$host', '/all']);
      for (final line in LineSplitter.split(s ?? '')) {
        final m = RegExp(r'^(\S.*?)\s{2,}(Disk|Platte|Datenträger)\b')
            .firstMatch(line);
        if (m != null) shares.add(m.group(1)!.trim());
      }
    } else if (Platform.isMacOS) {
      final s = await run('smbutil', ['view', '-G', '//$host']);
      for (final line in LineSplitter.split(s ?? '')) {
        final m = RegExp(r'^(\S.*?)\s+Disk\b').firstMatch(line);
        if (m != null) shares.add(m.group(1)!.trim());
      }
    } else {
      final s = await run('smbclient', ['-L', '//$host', '-N', '-g']);
      for (final line in LineSplitter.split(s ?? '')) {
        if (line.startsWith('Disk|')) {
          final n = line.split('|')[1];
          if (!n.endsWith(r'$')) shares.add(n);
        }
      }
      if (shares.isEmpty) {
        final g = await run('gio', ['list', 'smb://$host/']);
        for (final line in LineSplitter.split(g ?? '')) {
          final n = line.trim();
          if (n.isNotEmpty && !n.endsWith(r'$')) shares.add(n);
        }
      }
    }
    // NFS-Exporte
    if (!Platform.isWindows) {
      final s =
          await run('showmount', ['-e', '--no-headers', host]) ??
          await run('showmount', ['-e', host]);
      for (final line in LineSplitter.split(s ?? '')) {
        if (line.startsWith('/')) {
          shares.add('nfs:${line.split(RegExp(r'\s+')).first}');
        }
      }
    }
    return shares.toList()..sort();
  }

  // ------------------------------------------------------------ Einhängen

  /// Hängt eine Netzwerkadresse ein und liefert den lokalen Pfad.
  /// [url]: smb://host/share, sftp://user@host/pfad, ftp://, dav(s)://, nfs://
  static Future<String> mount(
    String url, {
    String? user,
    String? domain,
    String? password,
  }) async {
    final u = Uri.parse(url);
    final scheme = u.scheme.toLowerCase();
    final host = u.host;
    final segs = u.pathSegments.where((s) => s.isNotEmpty).toList();
    if (Platform.isAndroid || Platform.isIOS) {
      throw const FileSystemException('mobile');
    }
    if (Platform.isWindows) {
      if (scheme == 'smb') {
        final unc = '\\\\$host\\${segs.join('\\')}';
        if (user != null && user.isNotEmpty) {
          final who = domain != null && domain.isNotEmpty
              ? '$domain\\$user'
              : user;
          final r = await Process.run('net', [
            'use',
            '\\\\$host\\${segs.first}',
            password ?? '',
            '/user:$who',
            '/persistent:no',
          ]);
          if (r.exitCode != 0 && !'${r.stderr}'.contains('1219')) {
            throw ProcessException('net', [], '${r.stderr}'.trim());
          }
        }
        return unc;
      }
      if (scheme == 'dav' ||
          scheme == 'davs' ||
          scheme == 'https' ||
          scheme == 'http') {
        final web =
            '${scheme == 'dav' || scheme == 'http' ? 'http' : 'https'}://$host${u.path}';
        final r = await Process.run('net', [
          'use',
          '*',
          web,
          ?password,
          if (user != null && user.isNotEmpty) '/user:$user',
        ]);
        final m = RegExp(r'([A-Z]:)').firstMatch('${r.stdout}');
        if (r.exitCode != 0 || m == null) {
          throw ProcessException('net', [], '${r.stderr}'.trim());
        }
        return '${m.group(1)}\\';
      }
      throw FileSystemException('unsupported:$scheme');
    }
    if (Platform.isMacOS) {
      final cred = user != null && user.isNotEmpty
          ? '${Uri.encodeComponent(user)}${password != null ? ':${Uri.encodeComponent(password)}' : ''}@'
          : '';
      final target =
          '${scheme == 'dav'
              ? 'http'
              : scheme == 'davs'
              ? 'https'
              : scheme}://$cred$host${u.path}';
      final r = await Process.run('osascript', [
        '-e',
        'mount volume "$target"',
      ]);
      if (r.exitCode != 0) {
        throw ProcessException('osascript', [], '${r.stderr}'.trim());
      }
      final m = RegExp(r'file (.+)$').firstMatch('${r.stdout}'.trim());
      if (m != null) {
        return '/Volumes/${m.group(1)!.split(':').first}';
      }
      return '/Volumes/${segs.isNotEmpty ? segs.first : host}';
    }
    // Linux: GNOME gvfs („gio mount“), genau wie Nautilus
    var gioUrl = url;
    if (scheme == 'nfs') gioUrl = 'nfs://$host${u.path}';
    final args = ['mount', gioUrl];
    final anonymous = user == null || user.isEmpty;
    if (anonymous && scheme == 'smb') args.insert(1, '-a');
    final proc = await Process.start('gio', args);
    if (!anonymous) {
      // gio fragt nacheinander Benutzer, Domäne und Passwort ab
      proc.stdin.writeln(user);
      if (scheme == 'smb') proc.stdin.writeln(domain ?? 'WORKGROUP');
      proc.stdin.writeln(password ?? '');
    }
    await proc.stdin.close();
    final err = await proc.stderr.transform(utf8.decoder).join();
    final code = await proc.exitCode;
    if (code != 0 &&
        !err.contains('already mounted') &&
        !err.contains('bereits eingehängt')) {
      throw ProcessException('gio', args, err.trim(), code);
    }
    // GIO kennt den FUSE-Pfad selbst
    final viaGio = await GioFs.localPath(gioUrl);
    if (viaGio != null) return viaGio;
    final root = await DeviceService.gvfsRoot();
    if (root != null) {
      final h = host.toLowerCase();
      final want = scheme == 'smb'
          ? 'smb-share'
          : scheme == 'davs'
          ? 'dav'
          : scheme;
      await for (final e in Directory(root).list()) {
        final g = DeviceService.parseGvfsName(p.basename(e.path));
        if (!g.scheme.startsWith(want)) continue;
        final gh = (g.args['server'] ?? g.args['host'] ?? '').toLowerCase();
        if (gh != h && !gh.startsWith('$h.')) continue;
        if (scheme == 'smb' &&
            segs.isNotEmpty &&
            (g.args['share'] ?? '').toLowerCase() != segs.first.toLowerCase()) {
          continue;
        }
        final rest = scheme == 'smb' ? segs.skip(1) : segs;
        return p.joinAll([e.path, ...rest]);
      }
    }
    // Kein FUSE (gvfsd-fuse fehlt): über GIO-URIs arbeiten
    GioFs.markNoFuse(gioUrl);
    return gioUrl;
  }
}

class NbResult {
  NbResult(
    this.ip,
    this.name,
    this.group,
    this.isDc,
    this.isMaster,
    this.fileServer,
    this.mac,
  );
  final String ip;
  final String name;
  final String? group;
  final bool isDc;
  final bool isMaster;
  final bool fileServer;
  final String? mac;
}

class _MdnsResult {
  _MdnsResult(this.ip, this.host);
  final String ip;
  final String host;
  String instance = '';
  String? model;
  final Set<NetService> services = {};
}
