/// Cloud-Laufwerke: Microsoft OneDrive (Graph-API) und Google Drive (Drive v3).
///
/// Pfade sehen aus wie `onedrive://<konto>/Ordner/Datei.txt` bzw.
/// `gdrive://<konto>/Ordner/Datei.txt`. Die Anmeldung läuft über OAuth 2.0:
/// OneDrive mit dem Gerätecode-Verfahren, Google Drive über den Browser mit
/// Rückleitung an 127.0.0.1 (PKCE). Die nötige Client-ID trägt man einmal in
/// den Einstellungen ein (siehe docs/CLOUD.md).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/config.dart';
import 'fs.dart';

enum CloudProvider { onedrive, gdrive }

class CloudAccount {
  CloudAccount({
    required this.id,
    required this.provider,
    required this.name,
    required this.clientId,
    this.clientSecret,
    this.refreshToken,
  });

  final String id;
  final CloudProvider provider;
  String name;
  final String clientId;
  final String? clientSecret;
  String? refreshToken;
  String? accessToken;
  DateTime expires = DateTime.fromMillisecondsSinceEpoch(0);
  int? quotaTotal;
  int? quotaUsed;

  String get scheme =>
      provider == CloudProvider.onedrive ? 'onedrive' : 'gdrive';
  String get root => '$scheme://$id';

  Map<String, dynamic> toJson() => {
    'id': id,
    'provider': provider.name,
    'name': name,
    'clientId': clientId,
    'clientSecret': clientSecret,
    'refreshToken': refreshToken,
  };

  factory CloudAccount.fromJson(Map<String, dynamic> j) => CloudAccount(
    id: j['id'] as String,
    provider: CloudProvider.values.byName(j['provider'] as String),
    name: j['name'] as String? ?? '',
    clientId: j['clientId'] as String? ?? '',
    clientSecret: j['clientSecret'] as String?,
    refreshToken: j['refreshToken'] as String?,
  );
}

class DeviceCode {
  DeviceCode(
    this.userCode,
    this.verificationUri,
    this.deviceCode,
    this.interval,
    this.message,
  );
  final String userCode;
  final String verificationUri;
  final String deviceCode;
  final int interval;
  final String message;
}

class CloudException implements Exception {
  CloudException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CloudService extends ChangeNotifier {
  CloudService._();
  static final CloudService instance = CloudService._();

  final List<CloudAccount> accounts = [];
  final Map<String, String> _gIds = {}; // gdrive-Pfad → Datei-ID
  final Map<String, String> _gMime = {};
  final _http = HttpClient()..connectionTimeout = const Duration(seconds: 20);

  static bool isCloud(String path) =>
      path.startsWith('onedrive://') || path.startsWith('gdrive://');

  // ------------------------------------------------------------ Speicherung

  Future<File> _file() async =>
      File(p.join(await ConfigStore.dir(), 'cloud-accounts.json'));

  Future<void> load() async {
    try {
      final f = await _file();
      if (!await f.exists()) return;
      final list = jsonDecode(await f.readAsString()) as List;
      accounts
        ..clear()
        ..addAll(list.cast<Map>().map((m) => CloudAccount.fromJson(m.cast())));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> save() async {
    final f = await _file();
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(accounts));
    if (!Platform.isWindows) {
      // Tokens nur für den eigenen Benutzer lesbar
      await Process.run('chmod', ['600', f.path]);
    }
    notifyListeners();
  }

  Future<void> remove(CloudAccount a) async {
    accounts.remove(a);
    await save();
  }

  CloudAccount accountOf(String path) {
    final u = Uri.parse(path);
    return accounts.firstWhere(
      (a) => a.id == u.host,
      orElse: () => throw CloudException('Konto nicht gefunden: ${u.host}'),
    );
  }

  /// Pfad innerhalb des Kontos, ohne führenden Schrägstrich.
  static String rel(String path) {
    final i = path.indexOf('://');
    final rest = path.substring(i + 3);
    final j = rest.indexOf('/');
    if (j < 0) return '';
    return rest.substring(j + 1).replaceAll(RegExp(r'/+$'), '');
  }

  static String parent(String path) {
    final r = rel(path);
    final base = path
        .substring(0, path.length - (r.isEmpty ? 0 : r.length + 1))
        .replaceAll(RegExp(r'/+$'), '');
    if (r.isEmpty) return base;
    final i = r.lastIndexOf('/');
    return i < 0 ? base : '$base/${r.substring(0, i)}';
  }

  String displayPath(String path) {
    try {
      final a = accountOf(path);
      final label = a.provider == CloudProvider.onedrive
          ? 'OneDrive'
          : 'Google Drive';
      final r = rel(path);
      return r.isEmpty ? '$label (${a.name})' : '$label (${a.name})/$r';
    } catch (_) {
      return path;
    }
  }

  // ----------------------------------------------------------------- HTTP

  Future<(int, dynamic, HttpHeaders)> _req(
    String method,
    String url, {
    Map<String, String>? headers,
    Object? json,
    Map<String, String>? form,
    List<int>? body,
    CloudAccount? auth,
    bool raw = false,
  }) async {
    final req = await _http.openUrl(method, Uri.parse(url));
    if (auth != null) {
      req.headers.set('Authorization', 'Bearer ${await _token(auth)}');
    }
    headers?.forEach(req.headers.set);
    List<int>? data = body;
    if (json != null) {
      req.headers.contentType = ContentType.json;
      data = utf8.encode(jsonEncode(json));
    } else if (form != null) {
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      data = utf8.encode(Uri(queryParameters: form).query);
    }
    if (data != null) {
      req.contentLength = data.length;
      req.add(data);
    }
    final res = await req.close();
    if (raw) return (res.statusCode, res, res.headers);
    final text = await res.transform(utf8.decoder).join();
    dynamic parsed;
    try {
      parsed = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      parsed = text;
    }
    return (res.statusCode, parsed, res.headers);
  }

  Never _fail(int code, dynamic body) {
    var msg = '$code';
    if (body is Map) {
      final e = body['error'];
      msg = e is Map
          ? '${e['code'] ?? code}: ${e['message'] ?? ''}'
          : '${body['error_description'] ?? e ?? code}';
    }
    throw CloudException(msg);
  }

  Future<String> _token(CloudAccount a) async {
    if (a.accessToken != null && DateTime.now().isBefore(a.expires)) {
      return a.accessToken!;
    }
    if (a.refreshToken == null) throw CloudException('Bitte erneut anmelden');
    final url = a.provider == CloudProvider.onedrive
        ? 'https://login.microsoftonline.com/common/oauth2/v2.0/token'
        : 'https://oauth2.googleapis.com/token';
    final (code, body, _) = await _req(
      'POST',
      url,
      form: {
        'client_id': a.clientId,
        if (a.clientSecret != null && a.clientSecret!.isNotEmpty)
          'client_secret': a.clientSecret!,
        'grant_type': 'refresh_token',
        'refresh_token': a.refreshToken!,
        if (a.provider == CloudProvider.onedrive) 'scope': _msScope,
      },
    );
    if (code != 200) _fail(code, body);
    _applyToken(a, body as Map);
    await save();
    return a.accessToken!;
  }

  void _applyToken(CloudAccount a, Map body) {
    a.accessToken = body['access_token'] as String;
    if (body['refresh_token'] != null) {
      a.refreshToken = body['refresh_token'] as String;
    }
    a.expires = DateTime.now().add(
      Duration(seconds: ((body['expires_in'] as num?)?.toInt() ?? 3600) - 60),
    );
  }

  static String _newId() => Random.secure().nextInt(1 << 32).toRadixString(36);

  // --------------------------------------------------------------- OneDrive

  static const _msScope = 'Files.ReadWrite.All User.Read offline_access';
  static const _graph = 'https://graph.microsoft.com/v1.0';

  Future<DeviceCode> oneDriveStart(String clientId) async {
    final (code, body, _) = await _req(
      'POST',
      'https://login.microsoftonline.com/common/oauth2/v2.0/devicecode',
      form: {'client_id': clientId, 'scope': _msScope},
    );
    if (code != 200) _fail(code, body);
    final m = body as Map;
    return DeviceCode(
      m['user_code'] as String,
      m['verification_uri'] as String,
      m['device_code'] as String,
      (m['interval'] as num?)?.toInt() ?? 5,
      m['message'] as String? ?? '',
    );
  }

  Future<CloudAccount> oneDriveFinish(
    String clientId,
    DeviceCode dc, {
    bool Function()? cancelled,
  }) async {
    final a = CloudAccount(
      id: 'od${_newId()}',
      provider: CloudProvider.onedrive,
      name: 'OneDrive',
      clientId: clientId,
    );
    final deadline = DateTime.now().add(const Duration(minutes: 15));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(Duration(seconds: dc.interval));
      if (cancelled?.call() ?? false) throw CloudException('Abgebrochen');
      final (code, body, _) = await _req(
        'POST',
        'https://login.microsoftonline.com/common/oauth2/v2.0/token',
        form: {
          'client_id': clientId,
          'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
          'device_code': dc.deviceCode,
        },
      );
      if (code == 200) {
        _applyToken(a, body as Map);
        final (c2, me, _) = await _req('GET', '$_graph/me/drive', auth: a);
        if (c2 == 200) {
          final owner = (me as Map)['owner']?['user'];
          a.name =
              owner?['email'] as String? ??
              owner?['displayName'] as String? ??
              'OneDrive';
        }
        accounts.add(a);
        await save();
        return a;
      }
      final err = body is Map ? body['error'] : null;
      if (err == 'authorization_pending' || err == 'slow_down') continue;
      _fail(code, body);
    }
    throw CloudException('Zeit abgelaufen');
  }

  static String _enc(String r) =>
      r.split('/').map(Uri.encodeComponent).join('/');

  String _odItem(String path) {
    final r = rel(path);
    return r.isEmpty
        ? '$_graph/me/drive/root'
        : '$_graph/me/drive/root:/${_enc(r)}:';
  }

  Future<List<Entry>> _odList(String path) async {
    final a = accountOf(path);
    final out = <Entry>[];
    final r = rel(path);
    String? url = r.isEmpty
        ? '$_graph/me/drive/root/children?\$top=999'
        : '$_graph/me/drive/root:/${_enc(r)}:/children?\$top=999';
    while (url != null) {
      final (code, body, _) = await _req('GET', url, auth: a);
      if (code != 200) _fail(code, body);
      for (final it in ((body as Map)['value'] as List).cast<Map>()) {
        out.add(
          Entry(
            '${path.replaceAll(RegExp(r'/+$'), '')}/${it['name']}',
            it['folder'] != null,
            (it['size'] as num?)?.toInt() ?? 0,
            DateTime.tryParse(it['lastModifiedDateTime'] as String? ?? '') ??
                DateTime(1970),
          ),
        );
      }
      url = body['@odata.nextLink'] as String?;
    }
    return out;
  }

  // ----------------------------------------------------------- Google Drive

  static const _gScope = 'https://www.googleapis.com/auth/drive';
  static const _gApi = 'https://www.googleapis.com/drive/v3';

  /// Anmeldung über den Browser. [openUrl] öffnet die Anmeldeseite.
  Future<CloudAccount> googleLogin(
    String clientId,
    String clientSecret,
    Future<void> Function(String url) openUrl,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirect = 'http://127.0.0.1:${server.port}';
    final verifier = base64Url
        .encode(List.generate(48, (_) => Random.secure().nextInt(256)))
        .replaceAll('=', '');
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final state = _newId();
    final url = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': redirect,
      'response_type': 'code',
      'scope': '$_gScope openid email',
      'code_challenge': challenge,
      'code_challenge_method': 'S256',
      'access_type': 'offline',
      'prompt': 'consent',
      'state': state,
    }).toString();
    await openUrl(url);
    String? authCode;
    try {
      await for (final req in server.timeout(const Duration(minutes: 10))) {
        final q = req.uri.queryParameters;
        final ok = q['state'] == state && q['code'] != null;
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.html
          ..write(
            '<html><body style="font-family:sans-serif;text-align:center;padding:4em">'
            '<h2>VerzeichnisOpus</h2><p>${ok ? 'Anmeldung erfolgreich. Du kannst dieses Fenster schließen.' : 'Anmeldung fehlgeschlagen: ${q['error'] ?? ''}'}</p></body></html>',
          );
        await req.response.close();
        if (q['state'] == state) {
          authCode = q['code'];
          break;
        }
      }
    } on TimeoutException {
      throw CloudException('Zeit abgelaufen');
    } finally {
      await server.close(force: true);
    }
    if (authCode == null) throw CloudException('Anmeldung abgelehnt');
    final (code, body, _) = await _req(
      'POST',
      'https://oauth2.googleapis.com/token',
      form: {
        'client_id': clientId,
        'client_secret': clientSecret,
        'code': authCode,
        'code_verifier': verifier,
        'grant_type': 'authorization_code',
        'redirect_uri': redirect,
      },
    );
    if (code != 200) _fail(code, body);
    final a = CloudAccount(
      id: 'gd${_newId()}',
      provider: CloudProvider.gdrive,
      name: 'Google Drive',
      clientId: clientId,
      clientSecret: clientSecret,
    );
    _applyToken(a, body as Map);
    final (c2, about, _) = await _req(
      'GET',
      '$_gApi/about?fields=user',
      auth: a,
    );
    if (c2 == 200) {
      a.name = (about as Map)['user']?['emailAddress'] as String? ?? a.name;
    }
    accounts.add(a);
    await save();
    return a;
  }

  Future<String> _gId(String path) async {
    final a = accountOf(path);
    final r = rel(path);
    if (r.isEmpty) return 'root';
    final known = _gIds[path];
    if (known != null) return known;
    var id = 'root';
    var cur = a.root;
    for (final seg in r.split('/')) {
      cur = '$cur/$seg';
      final cached = _gIds[cur];
      if (cached != null) {
        id = cached;
        continue;
      }
      final q =
          "name = '${seg.replaceAll(r'\', r'\\').replaceAll("'", r"\'")}' and '$id' in parents and trashed = false";
      final (code, body, _) = await _req(
        'GET',
        '$_gApi/files?q=${Uri.encodeQueryComponent(q)}&fields=files(id,mimeType)&supportsAllDrives=true',
        auth: a,
      );
      if (code != 200) _fail(code, body);
      final files = (body as Map)['files'] as List;
      if (files.isEmpty) throw CloudException('Nicht gefunden: $seg');
      id = files.first['id'] as String;
      _gIds[cur] = id;
      _gMime[cur] = files.first['mimeType'] as String;
    }
    return id;
  }

  static const _gExport = {
    'application/vnd.google-apps.document': (
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      '.docx',
    ),
    'application/vnd.google-apps.spreadsheet': (
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      '.xlsx',
    ),
    'application/vnd.google-apps.presentation': (
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      '.pptx',
    ),
    'application/vnd.google-apps.drawing': ('application/pdf', '.pdf'),
  };

  Future<List<Entry>> _gList(String path) async {
    final a = accountOf(path);
    final parentId = await _gId(path);
    final out = <Entry>[];
    String? page;
    do {
      final q = "'$parentId' in parents and trashed = false";
      final url =
          '$_gApi/files?q=${Uri.encodeQueryComponent(q)}&pageSize=1000'
          '&fields=nextPageToken,files(id,name,mimeType,size,modifiedTime)'
          '${page != null ? '&pageToken=$page' : ''}';
      final (code, body, _) = await _req('GET', url, auth: a);
      if (code != 200) _fail(code, body);
      for (final f in ((body as Map)['files'] as List).cast<Map>()) {
        final mime = f['mimeType'] as String;
        final folder = mime == 'application/vnd.google-apps.folder';
        final exp = _gExport[mime];
        final name =
            '${f['name']}${exp != null && !(f['name'] as String).endsWith(exp.$2) ? exp.$2 : ''}';
        final full = '${path.replaceAll(RegExp(r'/+$'), '')}/$name';
        _gIds[full] = f['id'] as String;
        _gMime[full] = mime;
        out.add(
          Entry(
            full,
            folder,
            int.tryParse('${f['size'] ?? 0}') ?? 0,
            DateTime.tryParse(f['modifiedTime'] as String? ?? '') ??
                DateTime(1970),
          ),
        );
      }
      page = body['nextPageToken'] as String?;
    } while (page != null);
    return out;
  }

  // ----------------------------------------------------------- Operationen

  Future<List<Entry>> list(String path) async {
    final a = accountOf(path);
    return a.provider == CloudProvider.onedrive ? _odList(path) : _gList(path);
  }

  Future<void> quota(CloudAccount a) async {
    try {
      if (a.provider == CloudProvider.onedrive) {
        final (code, body, _) = await _req(
          'GET',
          '$_graph/me/drive?\$select=quota',
          auth: a,
        );
        if (code == 200) {
          a.quotaTotal = ((body as Map)['quota']?['total'] as num?)?.toInt();
          a.quotaUsed = (body['quota']?['used'] as num?)?.toInt();
        }
      } else {
        final (code, body, _) = await _req(
          'GET',
          '$_gApi/about?fields=storageQuota',
          auth: a,
        );
        if (code == 200) {
          a.quotaTotal = int.tryParse(
            '${(body as Map)['storageQuota']?['limit']}',
          );
          a.quotaUsed = int.tryParse('${body['storageQuota']?['usage']}');
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  /// Lädt eine Datei (oder rekursiv einen Ordner) herunter.
  Future<void> download(
    Entry e,
    String localDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  }) async {
    final target = p.join(localDir, e.name);
    if (e.isDir) {
      await Directory(target).create(recursive: true);
      for (final c in await list(e.path)) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        await download(c, target, onBytes: onBytes, cancelled: cancelled);
      }
      return;
    }
    final a = accountOf(e.path);
    String url;
    if (a.provider == CloudProvider.onedrive) {
      url = '${_odItem(e.path)}/content';
    } else {
      final id = await _gId(e.path);
      final exp = _gExport[_gMime[e.path]];
      url = exp != null
          ? '$_gApi/files/$id/export?mimeType=${Uri.encodeQueryComponent(exp.$1)}'
          : '$_gApi/files/$id?alt=media';
    }
    final (code, res, _) = await _req('GET', url, auth: a, raw: true);
    final stream = res as HttpClientResponse;
    if (code != 200) {
      final text = await stream.transform(utf8.decoder).join();
      _fail(code, _tryJson(text));
    }
    final sink = File(target).openWrite();
    var done = 0;
    try {
      await for (final chunk in stream) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        sink.add(chunk);
        done += chunk.length;
        onBytes?.call(done, e.size);
      }
    } finally {
      await sink.close();
    }
    try {
      await File(target).setLastModified(e.modified);
    } catch (_) {}
  }

  dynamic _tryJson(String s) {
    try {
      return jsonDecode(s);
    } catch (_) {
      return s;
    }
  }

  /// Lädt eine lokale Datei oder einen Ordner in [destDir] (Cloud-Pfad) hoch.
  Future<void> upload(
    String local,
    String destDir, {
    void Function(int done, int total)? onBytes,
    bool Function()? cancelled,
  }) async {
    final name = p.basename(local);
    if (await FileSystemEntity.isDirectory(local)) {
      final sub = await mkdir(destDir, name);
      await for (final e in Directory(local).list()) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        await upload(e.path, sub, onBytes: onBytes, cancelled: cancelled);
      }
      return;
    }
    final a = accountOf(destDir);
    final f = File(local);
    final size = await f.length();
    const chunk = 10 * 320 * 1024; // Vielfaches von 320 KiB (Graph)
    String sessionUrl;
    if (a.provider == CloudProvider.onedrive) {
      final r = rel(destDir);
      final item =
          '$_graph/me/drive/root:/${_enc(r.isEmpty ? name : '$r/$name')}:';
      final (code, body, _) = await _req(
        'POST',
        '$item/createUploadSession',
        json: {
          'item': {'@microsoft.graph.conflictBehavior': 'replace'},
        },
        auth: a,
      );
      if (code != 200) _fail(code, body);
      sessionUrl = (body as Map)['uploadUrl'] as String;
    } else {
      final parentId = await _gId(destDir);
      final (code, body, headers) = await _req(
        'POST',
        'https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable',
        json: {
          'name': name,
          'parents': [parentId],
        },
        headers: {'X-Upload-Content-Length': '$size'},
        auth: a,
      );
      if (code != 200) _fail(code, body);
      sessionUrl = headers.value('location')!;
    }
    final raf = await f.open();
    try {
      var off = 0;
      if (size == 0) {
        final (code, body, _) = await _req(
          'PUT',
          sessionUrl,
          body: const [],
          headers: {'Content-Range': 'bytes */0'},
          auth: a.provider == CloudProvider.gdrive ? a : null,
        );
        if (code >= 300) _fail(code, body);
      }
      while (off < size) {
        if (cancelled?.call() ?? false) throw OpCancelled();
        final data = await raf.read(min(chunk, size - off));
        final end = off + data.length - 1;
        final (code, body, _) = await _req(
          'PUT',
          sessionUrl,
          body: data,
          headers: {'Content-Range': 'bytes $off-$end/$size'},
          auth: a.provider == CloudProvider.gdrive ? a : null,
        );
        if (code != 200 && code != 201 && code != 202 && code != 308) {
          _fail(code, body);
        }
        off = end + 1;
        onBytes?.call(off, size);
      }
    } finally {
      await raf.close();
    }
  }

  Future<String> mkdir(String parentPath, String name) async {
    final a = accountOf(parentPath);
    final full = '${parentPath.replaceAll(RegExp(r'/+$'), '')}/$name';
    if (a.provider == CloudProvider.onedrive) {
      final r = rel(parentPath);
      final url = r.isEmpty
          ? '$_graph/me/drive/root/children'
          : '$_graph/me/drive/root:/${_enc(r)}:/children';
      final (code, body, _) = await _req(
        'POST',
        url,
        json: {
          'name': name,
          'folder': <String, dynamic>{},
          '@microsoft.graph.conflictBehavior': 'replace',
        },
        auth: a,
      );
      if (code >= 300 && code != 409) _fail(code, body);
    } else {
      final (code, body, _) = await _req(
        'POST',
        '$_gApi/files',
        json: {
          'name': name,
          'mimeType': 'application/vnd.google-apps.folder',
          'parents': [await _gId(parentPath)],
        },
        auth: a,
      );
      if (code >= 300) _fail(code, body);
      _gIds[full] = (body as Map)['id'] as String;
    }
    return full;
  }

  Future<void> delete(String path) async {
    final a = accountOf(path);
    if (a.provider == CloudProvider.onedrive) {
      final (code, body, _) = await _req('DELETE', _odItem(path), auth: a);
      if (code >= 300) _fail(code, body);
    } else {
      // In den Google-Papierkorb verschieben
      final (code, body, _) = await _req(
        'PATCH',
        '$_gApi/files/${await _gId(path)}',
        json: {'trashed': true},
        auth: a,
      );
      if (code >= 300) _fail(code, body);
      _gIds.remove(path);
    }
  }

  Future<void> rename(String path, String newName) async {
    final a = accountOf(path);
    final url = a.provider == CloudProvider.onedrive
        ? _odItem(path)
        : '$_gApi/files/${await _gId(path)}';
    final (code, body, _) = await _req(
      'PATCH',
      url,
      json: {'name': newName},
      auth: a,
    );
    if (code >= 300) _fail(code, body);
    _gIds.remove(path);
  }

  // -------------------------------------------------- Sync-Ordner erkennen

  /// Findet lokale Sync-Ordner von OneDrive und Google Drive sowie
  /// GNOME-Online-Konten (gvfs) und rclone-Einhängepunkte.
  static Future<List<(String label, String path, CloudProvider)>>
  syncFolders() async {
    final out = <(String, String, CloudProvider)>[];
    final seen = <String>{};
    void add(String label, String path, CloudProvider pr) {
      if (seen.add(path)) out.add((label, path, pr));
    }

    final env = Platform.environment;
    final home = Fs.home();
    for (final k in ['OneDrive', 'OneDriveConsumer', 'OneDriveCommercial']) {
      final v = env[k];
      if (v != null && await Directory(v).exists()) {
        add(
          k == 'OneDriveCommercial' ? 'OneDrive (Arbeit)' : 'OneDrive',
          v,
          CloudProvider.onedrive,
        );
      }
    }
    try {
      await for (final e in Directory(home).list()) {
        final n = p.basename(e.path);
        if (e is Directory && n.startsWith('OneDrive')) {
          add(
            n.replaceFirst('OneDrive - ', 'OneDrive '),
            e.path,
            CloudProvider.onedrive,
          );
        }
        if (e is Directory &&
            (n == 'Google Drive' || n == 'GoogleDrive' || n == 'gdrive')) {
          add('Google Drive', e.path, CloudProvider.gdrive);
        }
      }
    } catch (_) {}
    // macOS: ~/Library/CloudStorage/OneDrive-… und GoogleDrive-…
    final cs = Directory(p.join(home, 'Library', 'CloudStorage'));
    if (await cs.exists()) {
      await for (final e in cs.list()) {
        final n = p.basename(e.path);
        if (n.startsWith('OneDrive')) {
          add(n.replaceAll('-', ' '), e.path, CloudProvider.onedrive);
        }
        if (n.startsWith('GoogleDrive')) {
          add(
            'Google Drive ${n.replaceFirst('GoogleDrive-', '')}',
            e.path,
            CloudProvider.gdrive,
          );
        }
      }
    }
    // Windows: Google Drive für Desktop als Laufwerk (G:)
    if (Platform.isWindows) {
      for (final d in ['G:\\My Drive', 'G:\\Meine Ablage']) {
        if (await Directory(d).exists()) {
          add('Google Drive', d, CloudProvider.gdrive);
        }
      }
    }
    // GNOME Online-Konten
    if (Platform.isLinux) {
      try {
        final r = await Process.run('id', ['-u']);
        final gvfs = Directory('/run/user/${'${r.stdout}'.trim()}/gvfs');
        if (await gvfs.exists()) {
          await for (final e in gvfs.list()) {
            final n = p.basename(e.path);
            final user = RegExp(r'user=([^,]+)').firstMatch(n)?.group(1);
            final host = RegExp(r'host=([^,]+)').firstMatch(n)?.group(1);
            if (n.startsWith('google-drive:')) {
              add('Google Drive ($user@$host)', e.path, CloudProvider.gdrive);
            }
            if (n.startsWith('onedrive:')) {
              add(
                'OneDrive (${Uri.decodeComponent(user ?? host ?? '')})',
                e.path,
                CloudProvider.onedrive,
              );
            }
          }
        }
      } catch (_) {}
    }
    return out;
  }
}
