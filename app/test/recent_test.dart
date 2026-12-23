import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/services/recent.dart';
import 'package:verzeichnis_opus/services/vfs.dart';

void main() {
  test('recently-used.xbel lesen (neueste zuerst, nur file://)', () {
    const xml = '''<?xml version="1.0"?>
<xbel version="1.0">
  <bookmark href="file:///home/a/alt.txt" added="2026-01-01T10:00:00Z" modified="2026-01-01T10:00:00Z" visited="2026-01-01T10:00:00Z"/>
  <bookmark href="file:///home/a/K%C3%BCche%20%26%20Bad.pdf" visited="2026-12-20T09:30:00.000000Z">
  </bookmark>
  <bookmark href="https://example.org/x" visited="2026-12-21T09:30:00Z"/>
</xbel>''';
    final r = RecentFiles.parse(xml);
    expect(r.map((e) => e.$1).toList(), [
      '/home/a/Küche & Bad.pdf',
      '/home/a/alt.txt',
    ]);
    expect(r.first.$2!.toUtc().day, 20);
  });

  test('Zuletzt verwendet ist ein virtueller Ort', () {
    expect(Vfs.isVirtual(Vfs.recent), isTrue);
    expect(Vfs.title(Vfs.recent, (k) => k), 'recent');
    expect(Vfs.crumbs(Vfs.recent, (k) => k).single.$2, Vfs.recent);
  });
}
