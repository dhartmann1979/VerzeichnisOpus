import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/models/buttons.dart';
import 'package:verzeichnis_opus/models/config.dart';
import 'package:verzeichnis_opus/models/templates.dart';
import 'package:verzeichnis_opus/services/fs.dart';

void main() {
  test('Konfiguration übersteht JSON-Rundreise', () {
    final c = AppConfig(themeId: 'neon', language: 'en');
    final c2 = AppConfig.fromJson(c.toJson());
    expect(c2.themeId, 'neon');
    expect(c2.language, 'en');
    expect(c2.banks.length, c.banks.length);
    expect(
      c2.banks.first.buttons.first.label,
      c.banks.first.buttons.first.label,
    );
    expect(c2.banks.first.buttons.first.bg, c.banks.first.buttons.first.bg);
  });

  test('Alle Vorlagen bauen gültige Bänke', () {
    for (final t in Templates.all) {
      final banks = t.build();
      expect(banks, isNotEmpty);
      for (final b in banks) {
        expect(
          ButtonBank.fromJson(b.toJson()).buttons.length,
          b.buttons.length,
        );
      }
    }
  });

  test('Wildcards', () {
    expect(Fs.matches('Bild.JPG', '*.jpg'), isTrue);
    expect(Fs.matches('a.txt', '*.jpg|*.txt'), isTrue);
    expect(Fs.matches('readme', 'read??'), isTrue);
    expect(Fs.matches('readme', '*.md'), isFalse);
  });

  test('Größenformat', () {
    expect(Fs.fmtSize(512), '512 B');
    expect(Fs.fmtSize(2048), '2.0 KB');
  });
}
