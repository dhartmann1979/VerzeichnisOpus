import 'package:flutter_test/flutter_test.dart';
import 'package:verzeichnis_opus/services/gio.dart';

const sample = '''
Volume(0): daniel@gmail.com
  Type: GProxyVolume (GProxyVolumeMonitorGoa)
  ids:
   uuid: 'google-drive://daniel@gmail.com/'
  uuid=google-drive://daniel@gmail.com/
  activation_root=google-drive://daniel@gmail.com/
  themed icons:  [google-drive]
  can_mount=1
  can_eject=0
  should_automount=0
Volume(1): Nextcloud
  Type: GProxyVolume (GProxyVolumeMonitorGoa)
  activation_root=davs://daniel@cloud.example.org/remote.php/webdav/
  can_mount=1
Drive(0): Pixel 8
  Type: GProxyDrive (GProxyVolumeMonitorMTP)
  Volume(0): Pixel 8
    Type: GProxyVolume (GProxyVolumeMonitorMTP)
    activation_root=mtp://Google_Pixel_8_3A1B2C/
    can_mount=1
    can_eject=0
Mount(0): Pixel 8 -> mtp://Google_Pixel_8_3A1B2C/
  Type: GProxyMount (GProxyVolumeMonitorMTP)
  default_location=mtp://Google_Pixel_8_3A1B2C/
  can_unmount=1
  can_eject=0
Volume(2): Canon EOS 250D
  Type: GProxyVolume (GProxyVolumeMonitorGPhoto2)
  activation_root=gphoto2://Canon_Inc._Canon_Digital_Camera/
Volume(3): USB-STICK
  Type: GProxyVolume (GProxyVolumeMonitorUDisks2)
  activation_root=file:///media/opus/USB-STICK
Mount(1): fotos on 172.17.0.2 -> smb://172.17.0.2/fotos/
  Type: GDaemonMount
  default_location=smb://172.17.0.2/fotos/
  can_unmount=1
  can_eject=0
''';

void main() {
  test('gio mount -li: Online-Konten, Handy, Kamera, Freigabe', () {
    final pl = GioFs.parseMountList(sample);
    String k(String n) => pl.firstWhere((x) => x.name == n).kind.name;
    expect(pl.map((x) => x.name), isNot(contains('USB-STICK')));
    expect(k('daniel@gmail.com'), 'account');
    expect(k('Nextcloud'), 'account');
    expect(k('Pixel 8'), 'phone');
    expect(pl.firstWhere((x) => x.name == 'Pixel 8').mounted, isTrue);
    expect(pl.where((x) => x.name == 'Pixel 8').length, 1);
    expect(k('Canon EOS 250D'), 'camera');
    final smb = pl.firstWhere((x) => x.uri.startsWith('smb://'));
    expect(smb.kind, GioKind.network);
    expect(smb.mounted && smb.canUnmount, isTrue);
  });

  test('gio list -u -l -a: Anzeigenamen und Typen', () {
    const text =
        'google-drive://d@gmail.com/0AAbc/1xYz\t2048\t(regular)\tstandard::display-name=Steuer 2026.pdf standard::content-type=application/pdf time::modified=1797556550\n'
        'google-drive://d@gmail.com/0AAbc/1Fold\t0\t(directory)\tstandard::display-name=Urlaub & Reisen standard::content-type=inode/directory time::modified=1797549170\n';
    final e = GioFs.parseList(text);
    expect(e.length, 2);
    expect(e[0].name, 'Steuer 2026.pdf');
    expect(e[0].isDir, isFalse);
    expect(e[0].size, 2048);
    expect(e[1].name, 'Urlaub & Reisen');
    expect(e[1].isDir, isTrue);
  });

  test('URIs: Eltern und Brotkrumen', () {
    GioFs.names['google-drive://d@gmail.com/0AAbc'] = 'Meine Ablage';
    expect(
      GioFs.parent('google-drive://d@gmail.com/0AAbc/1Fold'),
      'google-drive://d@gmail.com/0AAbc',
    );
    expect(
      GioFs.parent('google-drive://d@gmail.com/0AAbc'),
      'google-drive://d@gmail.com/',
    );
    final c = GioFs.crumbs('google-drive://d@gmail.com/0AAbc/1Fold');
    expect(c.first.$1, 'Google Drive (d@gmail.com)');
    expect(c[1].$1, 'Meine Ablage');
    expect(c.length, 3);
  });
}
