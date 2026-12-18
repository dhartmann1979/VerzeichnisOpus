import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/models/config.dart';
import 'package:verzeichnis_opus/services/cloud.dart';
import 'package:verzeichnis_opus/services/devices.dart';
import 'package:verzeichnis_opus/services/network.dart';
import 'package:verzeichnis_opus/services/vfs.dart';
import 'package:verzeichnis_opus/state/lister.dart';
import 'package:verzeichnis_opus/state/pane.dart';

void main() {
  test('Konfiguration v2: Layout, Tabs, Server', () {
    final c = AppConfig()
      ..tabs = [
        ['/a', '/b'],
        ['/c'],
      ]
      ..activeTabs = [1, 0]
      ..servers = ['smb://nas/daten']
      ..appearance = 'dark';
    final d = AppConfig.fromJson(c.toJson());
    expect(d.tabs, [
      ['/a', '/b'],
      ['/c'],
    ]);
    expect(d.activeTabs, [1, 0]);
    expect(d.servers, ['smb://nas/daten']);
    expect(d.appearance, 'dark');
    expect(d.modern, isTrue);
    // Alte Konfigurationen (0.1) starten im modernen Layout
    expect(AppConfig.fromJson({'themeId': 'wb13'}).modern, isTrue);
  });

  test('Tabs: hinzufügen, schließen, verschieben', () {
    final pn = PaneState([ListerState('/a')]);
    pn.add(ListerState('/b'));
    pn.add(ListerState('/c'));
    expect(pn.tabs.map((l) => l.path), ['/a', '/b', '/c']);
    expect(pn.current.path, '/c');
    pn.close(2);
    expect(pn.current.path, '/b');
    pn.move(1, 0);
    expect(pn.tabs.map((l) => l.path), ['/b', '/a']);
    expect(pn.current.path, '/b');
    pn.close(0);
    expect(pn.close(0), isNull, reason: 'letzter Tab bleibt offen');
  });

  test('Cloud-Pfade', () {
    expect(
      CloudService.rel('onedrive://od1/Dokumente/Brief.docx'),
      'Dokumente/Brief.docx',
    );
    expect(CloudService.rel('gdrive://g1'), '');
    expect(CloudService.parent('gdrive://g1/A/B'), 'gdrive://g1/A');
    expect(CloudService.parent('gdrive://g1/A'), 'gdrive://g1');
    expect(CloudService.isCloud('onedrive://od1x2y/A'), isTrue);
    // GNOME-Online-Konto (GVfs) ist kein eigenes Cloud-Konto
    expect(CloudService.isCloud('onedrive://daniel@outlook.com/'), isFalse);
    expect(Vfs.isVirtual('gdrive://x/y'), isTrue);
  });

  test('Netzwerk-Pfade', () {
    expect(Vfs.needsMount('smb://nas'), isFalse);
    expect(Vfs.needsMount('smb://nas/daten'), isTrue);
    expect(Vfs.needsMount('sftp://ich@server/'), isTrue);
    expect(Vfs.parent('smb://nas/daten'), 'smb://nas');
    expect(Vfs.parent('smb://nas'), Vfs.network);
    expect(
      Vfs.parent('/run/user/1000/gvfs/smb-share:server=nas,share=daten'),
      'smb://nas',
    );
    final c = Vfs.crumbs(
      '/run/user/1000/gvfs/smb-share:server=nas,share=daten/Fotos',
      (k) => k,
    );
    expect(c.map((e) => e.$1), ['network', 'nas', 'daten', 'Fotos']);
  });

  test('gvfs-Namen', () {
    final g = DeviceService.parseGvfsName(
      'smb-share:server=nas.local,share=daten',
    );
    expect(g.scheme, 'smb-share');
    expect(g.args['share'], 'daten');
    expect(
      DeviceService.parseGvfsName('sftp:host=pi,user=ich').args['user'],
      'ich',
    );
  });

  test('NetBIOS-Antwort auswerten', () {
    // Kopf + Name + RR + 3 Namen (DC01<00>, FIRMA<00> Gruppe, FIRMA<1C> Gruppe) + MAC
    final b = <int>[0x13, 0x37, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 0];
    b.add(32);
    b.addAll(List.filled(32, 0x41));
    b.add(0);
    b.addAll([0, 0x21, 0, 1, 0, 0, 0, 0, 0, 0x65]);
    b.add(3);
    List<int> name(String n, int suffix, bool group) => [
      ...n.padRight(15).codeUnits,
      suffix,
      group ? 0x84 : 0x04,
      0,
    ];
    b
      ..addAll(name('DC01', 0x00, false))
      ..addAll(name('FIRMA', 0x00, true))
      ..addAll(name('FIRMA', 0x1c, true))
      ..addAll([0x02, 0x42, 0xac, 0x11, 0x00, 0x04]);
    final r = NetworkService.parseNbstat(Uint8List.fromList(b), '10.0.0.4')!;
    expect(r.name, 'DC01');
    expect(r.group, 'FIRMA');
    expect(r.isDc, isTrue);
    expect(r.mac, '02:42:ac:11:00:04');
  });

  test('DNS-SRV-Antwort auswerten', () {
    final b = <int>[0x42, 0x42, 0x81, 0x80, 0, 1, 0, 1, 0, 0, 0, 0];
    void name(String n) {
      for (final l in n.split('.')) {
        b.add(l.length);
        b.addAll(l.codeUnits);
      }
      b.add(0);
    }

    name('_ldap._tcp.dc._msdcs.firma.lan');
    b.addAll([0, 33, 0, 1]);
    b.addAll([0xc0, 12, 0, 33, 0, 1, 0, 0, 0, 60]);
    final rdata = <int>[0, 0, 0, 100, 1, 0x85];
    final target = <int>[];
    for (final l in 'dc01.firma.lan'.split('.')) {
      target.add(l.length);
      target.addAll(l.codeUnits);
    }
    target.add(0);
    rdata.addAll(target);
    b.addAll([0, rdata.length]);
    b.addAll(rdata);
    expect(NetworkService.parseSrv(Uint8List.fromList(b)), ['dc01.firma.lan']);
  });

  test('Rechner-Klassifizierung', () {
    final nas = NetHost('10.0.0.2')
      ..services.addAll({NetService.smb, NetService.dsm});
    expect(NetworkService.classify(nas), HostKind.nas);
    final pc = NetHost('10.0.0.3')
      ..netbiosName = 'BUERO'
      ..services.addAll({NetService.smb, NetService.rdp});
    expect(NetworkService.classify(pc), HostKind.windows);
    final printer = NetHost('10.0.0.9')..services.add(NetService.printer);
    expect(NetworkService.classify(printer), HostKind.printer);
  });
}
