/// Gemeinsame Schnittstelle für Orte ohne lokalen Dateipfad:
/// Cloud-Konten (OneDrive/Google über deren API) und GVfs-URIs.
library;

import 'cloud.dart';
import 'fs.dart';
import 'gio.dart';

abstract class RemoteFs {
  Future<List<Entry>> list(String path);
  Future<void> download(
    Entry e,
    String localDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  });
  Future<void> upload(
    String local,
    String destDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  });
  Future<String> mkdir(String parentPath, String name);
  Future<void> delete(String path);
  Future<void> rename(String path, String newName);

  static RemoteFs? of(String path) {
    if (CloudService.isCloud(path)) return CloudService.instance;
    if (GioFs.useUri(path)) return GioFs.instance;
    return null;
  }

  static bool isRemote(String path) => of(path) != null;
}
