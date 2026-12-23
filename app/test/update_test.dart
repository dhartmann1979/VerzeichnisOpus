import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/services/update.dart';

void main() {
  test('Versionen vergleichen', () {
    expect(UpdateService.compare('0.3.1', '0.3.0'), 1);
    expect(UpdateService.compare('0.3.0', '0.3.0'), 0);
    expect(UpdateService.compare('0.10.0', '0.9.9'), 1);
    expect(UpdateService.compare('1.0.0', '1.0.0-beta.1'), 1);
    expect(UpdateService.compare('0.3.0-beta.2', '0.3.0-beta.1'), 1);
    expect(UpdateService.compare('0.2.1', '0.3.0'), -1);
  });

  test('SHA256SUMS lesen', () {
    final h = 'a' * 64, g = 'b' * 64;
    final m = UpdateService.parseSums(
      '$h  VerzeichnisOpus-0.3.0-x86_64.AppImage\n$g *verzeichnisopus_0.3.0_amd64.deb\nMüll\n',
    );
    expect(m['VerzeichnisOpus-0.3.0-x86_64.AppImage'], h);
    expect(m['verzeichnisopus_0.3.0_amd64.deb'], g);
    expect(m.length, 2);
  });

  test('Passende Release-Datei je Installationsart', () {
    expect(
      UpdateService.assetFor(InstallKind.linuxPortable, '0.4.0'),
      'VerzeichnisOpus-0.4.0-linux-x86_64.tar.gz',
    );
    expect(
      UpdateService.assetFor(InstallKind.windowsSetup, '0.4.0'),
      'VerzeichnisOpus-0.4.0-windows-x64-Setup.exe',
    );
    expect(UpdateService.assetFor(InstallKind.ios, '0.4.0'), isNull);
  });
}
