import 'dart:io';

import 'package:dateinacht/models/config.dart';
import 'package:dateinacht/models/themes.dart';
import 'package:dateinacht/ui/icon_set.dart';
import 'package:dateinacht/ui/night_icon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Symbolsatz: jedes Symbol lässt sich zeichnen', () {
    for (final e in iconSet.entries) {
      final (lines, area, label) = e.value;
      final bounds = parseIconPath('$lines $area').getBounds();
      expect(bounds.longestSide, greaterThan(0), reason: e.key);
      expect(label, isNotEmpty, reason: e.key);
    }
  });

  test('Symbolsatz: jede Zuordnung zeigt auf ein vorhandenes Symbol', () {
    expect(edgyNames.values.toSet().difference(iconSet.keys.toSet()), isEmpty);
  });

  test('Neue Installationen starten im Tafkardarso-Design', () {
    expect(AppConfig().appearance, 'tafkardarso');
    expect(Themes.tafkardarso().edgy, isTrue);
  });

  test('Einstellungen von VerzeichnisOpus werden einmal übernommen', () async {
    final tmp = await Directory.systemTemp.createTemp('dateinacht');
    addTearDown(() => tmp.delete(recursive: true));
    final old = await Directory('${tmp.path}/alt').create();
    final neu = await Directory('${tmp.path}/neu').create();
    final target = File('${neu.path}/dateinacht.json');

    expect(await ConfigStore.importLegacyFrom(old, target), isFalse);

    await File('${old.path}/verzeichnisopus.json').writeAsString('{"a":1}');
    final cloud = File('${old.path}/cloud-accounts.json');
    await cloud.writeAsString('[]');
    if (!Platform.isWindows) {
      await Process.run('chmod', ['600', cloud.path]);
    }
    expect(await ConfigStore.importLegacyFrom(old, target), isTrue);
    expect(await target.readAsString(), '{"a":1}');
    final copy = File('${neu.path}/cloud-accounts.json');
    expect(await copy.exists(), isTrue);
    if (!Platform.isWindows) {
      expect((await copy.stat()).mode & 0x3F, 0);
    }
    expect(await cloud.exists(), isTrue);
  });
}
