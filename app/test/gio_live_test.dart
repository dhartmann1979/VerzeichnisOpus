// Live-Test gegen einen echten GVfs-Ort. Läuft nur mit VO_LIVE_GIO=<uri>,
// z. B. VO_LIVE_GIO=smb://172.17.0.2/fotos/ (Ort muss beschreibbar sein).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/services/gio.dart';

void main() {
  final uri = Platform.environment['VO_LIVE_GIO'];
  test(
    'GIO: auflisten, laden, hochladen, anlegen, umbenennen, löschen',
    () async {
      final g = GioFs.instance;
      final list = await g.list(uri!);
      expect(list, isNotEmpty);
      final file = list.firstWhere((e) => !e.isDir);
      final tmp = await Directory.systemTemp.createTemp('vo-gio');
      await g.download(file, tmp.path);
      expect(await File('${tmp.path}/${file.name}').length(), file.size);
      final dir = await g.mkdir(uri, 'VO Test');
      final local = File('${tmp.path}/hallo welt.txt')
        ..writeAsStringSync('Hallo');
      await g.upload(local.path, dir);
      var inDir = await g.list(dir);
      expect(inDir.map((e) => e.name), contains('hallo welt.txt'));
      await g.rename(inDir.first.path, 'umbenannt.txt');
      inDir = await g.list(dir);
      expect(inDir.single.name, 'umbenannt.txt');
      await g.delete(dir);
      expect(
        (await g.list(uri)).map((e) => e.name),
        isNot(contains('VO Test')),
      );
      await tmp.delete(recursive: true);
    },
    skip: uri == null ? 'VO_LIVE_GIO nicht gesetzt' : false,
  );
}
