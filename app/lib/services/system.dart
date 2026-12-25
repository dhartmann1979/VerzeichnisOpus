/// Anbindung an das Betriebssystem: Papierkorb, Systemfarben, Standardordner,
/// Lesezeichen, Terminal, „Öffnen mit“ und Fenstersteuerung.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import 'fs.dart';

/// Darstellung, die das System gerade bevorzugt.
class SystemLook {
  SystemLook({this.dark, this.accent, this.buttonLayout});

  /// true = dunkel, false = hell, null = unbekannt.
  final bool? dark;

  /// Akzentfarbe des Systems (ARGB) oder null.
  final int? accent;

  /// Fensterknöpfe, z. B. „appmenu:minimize,maximize,close“ (GNOME).
  final String? buttonLayout;
}

class SystemService {
  static const _channel = MethodChannel('dateinacht/window');

  static bool get isDesktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;
  static bool get isMobile => Platform.isAndroid || Platform.isIOS;

  /// Eigene Titelleiste (GNOME-Headerbar) ist aktiv, wenn der Linux-Runner
  /// keine Fensterdekoration zeichnet.
  static bool get customTitleBar =>
      Platform.isLinux && Platform.environment['VO_SYSTEM_TITLEBAR'] != '1';

  // ---------------------------------------------------------------- Aussehen

  /// GNOME-Akzentfarben (libadwaita 1.6, GNOME 47+).
  static const gnomeAccents = <String, int>{
    'blue': 0xff3584e4,
    'teal': 0xff2190a4,
    'green': 0xff3a944a,
    'yellow': 0xffc88800,
    'orange': 0xffed5b00,
    'red': 0xffe62d42,
    'pink': 0xffd56199,
    'purple': 0xff9141ac,
    'slate': 0xff6f8396,
  };

  static Future<String?> _run(String exe, List<String> args) async {
    try {
      final r = await Process.run(
        exe,
        args,
      ).timeout(const Duration(seconds: 4));
      if (r.exitCode != 0) return null;
      return (r.stdout as String).trim();
    } catch (_) {
      return null;
    }
  }

  static String _unquote(String s) => s.replaceAll("'", '').trim();

  static Future<SystemLook> look() async {
    if (Platform.isLinux) {
      final scheme = await _run('gsettings', [
        'get',
        'org.gnome.desktop.interface',
        'color-scheme',
      ]);
      final gtkTheme = await _run('gsettings', [
        'get',
        'org.gnome.desktop.interface',
        'gtk-theme',
      ]);
      final accent = await _run('gsettings', [
        'get',
        'org.gnome.desktop.interface',
        'accent-color',
      ]);
      final layout = await _run('gsettings', [
        'get',
        'org.gnome.desktop.wm.preferences',
        'button-layout',
      ]);
      bool? dark;
      if (scheme != null) {
        final s = _unquote(scheme);
        if (s == 'prefer-dark') dark = true;
        if (s == 'prefer-light' || s == 'default') dark = false;
      }
      if (dark != true && gtkTheme != null && gtkTheme.contains('dark')) {
        dark = true;
      }
      return SystemLook(
        dark: dark,
        accent: accent == null ? null : gnomeAccents[_unquote(accent)],
        buttonLayout: layout == null ? null : _unquote(layout),
      );
    }
    if (Platform.isWindows) {
      final out = await _run('reg', [
        'query',
        r'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize',
        '/v',
        'AppsUseLightTheme',
      ]);
      final acc = await _run('reg', [
        'query',
        r'HKCU\Software\Microsoft\Windows\DWM',
        '/v',
        'AccentColor',
      ]);
      bool? dark;
      if (out != null) dark = out.contains('0x0');
      int? accent;
      final m = RegExp(r'0x([0-9a-fA-F]{8})').firstMatch(acc ?? '');
      if (m != null) {
        // ABGR -> ARGB
        final v = int.parse(m.group(1)!, radix: 16);
        final r = v & 0xff, g = (v >> 8) & 0xff, b = (v >> 16) & 0xff;
        accent = 0xff000000 | (r << 16) | (g << 8) | b;
      }
      return SystemLook(dark: dark, accent: accent);
    }
    if (Platform.isMacOS) {
      final out = await _run('defaults', ['read', '-g', 'AppleInterfaceStyle']);
      final acc = await _run('defaults', ['read', '-g', 'AppleAccentColor']);
      const mac = {
        '-1': 0xff8c8c8c,
        '0': 0xffff5257,
        '1': 0xfff7821b,
        '2': 0xffffc600,
        '3': 0xff62ba46,
        '4': 0xff007aff,
        '5': 0xffa550a7,
        '6': 0xfff74f9e,
      };
      return SystemLook(
        dark: out?.toLowerCase() == 'dark',
        accent: acc == null ? 0xff007aff : mac[acc],
      );
    }
    return SystemLook();
  }

  // -------------------------------------------------------------- Ordner

  /// Benutzerordner nach XDG (Linux) bzw. Konvention (Windows/macOS).
  static Future<List<(String key, String path)>> userDirs() async {
    final home = Fs.home();
    final out = <(String, String)>[];
    final dirs = <String, String>{
      'desktop': 'Desktop',
      'documents': 'Documents',
      'downloads': 'Downloads',
      'pictures': 'Pictures',
      'music': 'Music',
      'videos': 'Videos',
    };
    if (Platform.isLinux) {
      // ~/.config/user-dirs.dirs enthält lokalisierte Namen („Bilder“ …)
      final f = File(p.join(home, '.config', 'user-dirs.dirs'));
      if (await f.exists()) {
        const keys = {
          'XDG_DESKTOP_DIR': 'desktop',
          'XDG_DOCUMENTS_DIR': 'documents',
          'XDG_DOWNLOAD_DIR': 'downloads',
          'XDG_PICTURES_DIR': 'pictures',
          'XDG_MUSIC_DIR': 'music',
          'XDG_VIDEOS_DIR': 'videos',
        };
        for (final line in await f.readAsLines()) {
          final m = RegExp(r'^(XDG_\w+_DIR)="(.*)"').firstMatch(line);
          if (m == null || !keys.containsKey(m.group(1))) continue;
          final v = m.group(2)!.replaceAll(r'$HOME', home);
          if (v != home && v != '$home/') {
            dirs[keys[m.group(1)]!] = p.relative(v, from: home);
          }
        }
      }
    }
    if (Platform.isMacOS) dirs['videos'] = 'Movies';
    for (final e in dirs.entries) {
      final d = p.join(home, e.value);
      if (await Directory(d).exists()) out.add((e.key, d));
    }
    return out;
  }

  /// Lesezeichen aus GTK/Nautilus (~/.config/gtk-3.0/bookmarks).
  static Future<List<(String label, String path)>> gtkBookmarks() async {
    if (!Platform.isLinux) return [];
    final out = <(String, String)>[];
    for (final rel in ['.config/gtk-3.0/bookmarks', '.gtk-bookmarks']) {
      final f = File(p.join(Fs.home(), rel));
      if (!await f.exists()) continue;
      for (final line in await f.readAsLines()) {
        if (!line.startsWith('file://')) continue;
        final sp = line.indexOf(' ');
        final uri = sp > 0 ? line.substring(0, sp) : line;
        final path = Uri.parse(uri).toFilePath();
        out.add((sp > 0 ? line.substring(sp + 1) : p.basename(path), path));
      }
      break;
    }
    return out;
  }

  /// Ordner des Papierkorbs (nur Linux begehbar).
  static String? trashDir() {
    if (Platform.isLinux) {
      final xdg = Platform.environment['XDG_DATA_HOME'];
      return p.join(
        xdg ?? p.join(Fs.home(), '.local', 'share'),
        'Trash',
        'files',
      );
    }
    if (Platform.isMacOS) return p.join(Fs.home(), '.Trash');
    return null;
  }

  static bool get hasTrash => !isMobile;

  /// Verschiebt Dateien in den Papierkorb des Systems.
  static Future<void> trash(List<String> paths) async {
    if (Platform.isLinux) {
      for (final path in paths) {
        final r = await _tryProcess('gio', ['trash', path]);
        if (!r) await _freedesktopTrash(path);
      }
    } else if (Platform.isWindows) {
      final script = StringBuffer(
        'Add-Type -AssemblyName Microsoft.VisualBasic;',
      );
      for (final path in paths) {
        final q = path.replaceAll("'", "''");
        script.write(
          "if (Test-Path -LiteralPath '$q' -PathType Container) "
          "{ [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory('$q','OnlyErrorDialogs','SendToRecycleBin') } "
          "else { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile('$q','OnlyErrorDialogs','SendToRecycleBin') };",
        );
      }
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        script.toString(),
      ]);
      if (r.exitCode != 0) throw FileSystemException('${r.stderr}');
    } else if (Platform.isMacOS) {
      final files = paths
          .map((s) => 'POSIX file "${s.replaceAll('"', r'\"')}"')
          .join(', ');
      final r = await Process.run('osascript', [
        '-e',
        'tell application "Finder" to delete {$files}',
      ]);
      if (r.exitCode != 0) throw FileSystemException('${r.stderr}');
    } else {
      throw const FileSystemException('Kein Papierkorb auf diesem System');
    }
  }

  static Future<bool> _tryProcess(String exe, List<String> args) async {
    try {
      final r = await Process.run(exe, args);
      return r.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  /// Papierkorb nach freedesktop.org-Spezifikation (Fallback ohne gio).
  static Future<void> _freedesktopTrash(String path) async {
    final base = p.dirname(trashDir()!);
    final files = Directory(p.join(base, 'files'));
    final info = Directory(p.join(base, 'info'));
    await files.create(recursive: true);
    await info.create(recursive: true);
    var name = p.basename(path);
    var i = 1;
    while (await FileSystemEntity.type(p.join(files.path, name)) !=
        FileSystemEntityType.notFound) {
      name = '${p.basenameWithoutExtension(path)}.$i${p.extension(path)}';
      i++;
    }
    final now = DateTime.now().toIso8601String().split('.').first;
    await File(p.join(info.path, '$name.trashinfo')).writeAsString(
      '[Trash Info]\nPath=${Uri.file(path).path}\nDeletionDate=$now\n',
    );
    await FileSystemEntity.type(path) == FileSystemEntityType.directory
        ? await Directory(path).rename(p.join(files.path, name))
        : await File(path).rename(p.join(files.path, name));
  }

  static Future<void> emptyTrash() async {
    if (Platform.isLinux) {
      if (await _tryProcess('gio', ['trash', '--empty'])) return;
      final base = Directory(p.dirname(trashDir()!));
      for (final sub in ['files', 'info']) {
        final d = Directory(p.join(base.path, sub));
        if (await d.exists()) {
          await for (final e in d.list()) {
            await e.delete(recursive: true);
          }
        }
      }
    } else if (Platform.isMacOS) {
      await Process.run('osascript', [
        '-e',
        'tell application "Finder" to empty trash',
      ]);
    } else if (Platform.isWindows) {
      await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        'Clear-RecycleBin -Force',
      ]);
    }
  }

  // --------------------------------------------------------------- Starten

  static Future<void> openWithSystem(String path) async {
    if (Platform.isWindows) {
      await Process.start('cmd', [
        '/c',
        'start',
        '',
        path,
      ], mode: ProcessStartMode.detached);
    } else if (Platform.isMacOS) {
      await Process.start('open', [path], mode: ProcessStartMode.detached);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [path], mode: ProcessStartMode.detached);
    } else {
      await launchUrl(Uri.file(path));
    }
  }

  /// „Öffnen mit …“-Dialog des Systems.
  static Future<void> openWith(String path) async {
    if (Platform.isWindows) {
      await Process.start('rundll32', [
        'shell32.dll,OpenAs_RunDLL',
        path,
      ], mode: ProcessStartMode.detached);
    } else if (Platform.isMacOS) {
      await Process.start('open', [
        '-R',
        path,
      ], mode: ProcessStartMode.detached);
    } else {
      // GNOME: Portal-Dialog über gio; ältere Systeme: xdg-open
      if (!await _tryProcess('gio', ['launch', '--help'])) {
        await openWithSystem(path);
        return;
      }
      await Process.start('xdg-open', [path], mode: ProcessStartMode.detached);
    }
  }

  static Future<void> openUrl(String url) async {
    if (!await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    )) {
      await openWithSystem(url);
    }
  }

  /// Öffnet ein Terminal im Ordner.
  static Future<void> terminal(String dir) async {
    if (Platform.isWindows) {
      if (await _tryProcess('where', ['wt'])) {
        await Process.start('wt', ['-d', dir], mode: ProcessStartMode.detached);
      } else {
        await Process.start('cmd', [
          '/c',
          'start',
          'powershell',
          '-NoExit',
          '-Command',
          "Set-Location -LiteralPath '${dir.replaceAll("'", "''")}'",
        ], mode: ProcessStartMode.detached);
      }
      return;
    }
    if (Platform.isMacOS) {
      await Process.start('open', [
        '-a',
        'Terminal',
        dir,
      ], mode: ProcessStartMode.detached);
      return;
    }
    for (final (exe, args) in [
      ('kgx', ['--working-directory', dir]),
      ('ptyxis', ['--new-window', '--working-directory', dir]),
      ('gnome-terminal', ['--working-directory', dir]),
      ('konsole', ['--workdir', dir]),
      ('xfce4-terminal', ['--working-directory', dir]),
      ('x-terminal-emulator', <String>[]),
      ('xterm', <String>[]),
    ]) {
      try {
        await Process.start(
          exe,
          args,
          workingDirectory: dir,
          mode: ProcessStartMode.detached,
        );
        return;
      } catch (_) {}
    }
  }

  /// Linux: Dateinacht als Standard-Dateimanager eintragen.
  static Future<String> makeDefaultFileManager() async {
    if (Platform.isLinux) {
      await ensureDesktopIntegration();
      final ok = await _tryProcess('xdg-mime', [
        'default',
        '$appId.desktop',
        'inode/directory',
        'application/x-gnome-saved-search',
      ]);
      // GIO direkt (für Systeme ohne xdg-utils)
      final gioOk = await _tryProcess('gio', [
        'mime',
        'inode/directory',
        '$appId.desktop',
      ]);
      await _writeFileManagerService();
      return ok || gioOk ? 'ok' : 'xdg-mime';
    }
    if (Platform.isWindows) {
      final exe = Platform.resolvedExecutable;
      final cmd = '"$exe" "%1"';
      for (final key in [
        r'HKCU\Software\Classes\Directory\shell\Dateinacht',
        r'HKCU\Software\Classes\Drive\shell\Dateinacht',
      ]) {
        await Process.run('reg', [
          'add',
          key,
          '/ve',
          '/d',
          'Mit Dateinacht öffnen',
          '/f',
        ]);
        await Process.run('reg', ['add', key, '/v', 'Icon', '/d', exe, '/f']);
        await Process.run('reg', [
          'add',
          '$key\\command',
          '/ve',
          '/d',
          cmd,
          '/f',
        ]);
      }
      return 'ok';
    }
    return 'unsupported';
  }

  // ------------------------------------------------ Vorlagen (Neues Dokument)

  /// Dateien aus dem XDG-Vorlagenordner (~/Vorlagen bzw. ~/Templates), wie
  /// GNOME Dateien sie unter „Neues Dokument“ anbietet.
  static List<String> templates = const [];

  static Future<void> loadTemplates() async {
    if (!Platform.isLinux) return;
    final dirs = <String>{};
    final x = await _run('xdg-user-dir', ['TEMPLATES']);
    if (x != null && x.isNotEmpty && x != Fs.home()) dirs.add(x);
    dirs.addAll([
      p.join(Fs.home(), 'Vorlagen'),
      p.join(Fs.home(), 'Templates'),
    ]);
    final out = <String>[];
    for (final d in dirs) {
      try {
        await for (final f in Directory(d).list()) {
          if (f is File && !p.basename(f.path).startsWith('.')) out.add(f.path);
        }
      } catch (_) {}
    }
    out.sort(
      (a, b) =>
          p.basename(a).toLowerCase().compareTo(p.basename(b).toLowerCase()),
    );
    templates = out.take(12).toList();
  }

  // ------------------------------------------- Standard-Dateimanager (Linux)

  static String get _fmServiceFile => p.join(
    Platform.environment['XDG_DATA_HOME'] ??
        p.join(Fs.home(), '.local', 'share'),
    'dbus-1',
    'services',
    'org.freedesktop.FileManager1.service',
  );

  /// D-Bus-Dienst im Benutzerverzeichnis: „Im Ordner anzeigen“ aus Firefox,
  /// Chrome, Downloads usw. startet dann Dateinacht, auch wenn es nicht
  /// läuft. Der Eintrag im Benutzerordner hat Vorrang vor dem von Nautilus.
  static Future<void> _writeFileManagerService() async {
    final exe =
        Platform.environment['APPIMAGE'] ??
        (await File('/usr/bin/dateinacht').exists()
            ? '/usr/bin/dateinacht'
            : Platform.resolvedExecutable);
    final f = File(_fmServiceFile);
    await f.parent.create(recursive: true);
    await f.writeAsString(
      '[D-BUS Service]\nName=org.freedesktop.FileManager1\nExec="$exe"\n',
    );
  }

  /// Ist Dateinacht Standard für Ordner?
  static Future<bool> isDefaultFileManager() async {
    if (!Platform.isLinux) return false;
    return await _defaultForFolders() == '$appId.desktop';
  }

  /// Eingetragener Starter für Ordner. Ohne xdg-mime (xdg-utils fehlt) wird
  /// die Benutzerdatei mimeapps.list direkt gelesen.
  static Future<String> _defaultForFolders() async {
    final r = await _run('xdg-mime', ['query', 'default', 'inode/directory']);
    if (r != null && r.trim().isNotEmpty) return r.trim();
    final config =
        Platform.environment['XDG_CONFIG_HOME'] ?? p.join(Fs.home(), '.config');
    final f = File(p.join(config, 'mimeapps.list'));
    if (!await f.exists()) return '';
    var inDefaults = false;
    for (final line in await f.readAsLines()) {
      if (line.startsWith('[')) {
        inDefaults = line.trim() == '[Default Applications]';
      } else if (inDefaults && line.startsWith('inode/directory=')) {
        return line.split('=').last.split(';').first.trim();
      }
    }
    return '';
  }

  /// Gibt die Rolle an GNOME Dateien (oder einen anderen Dateimanager) zurück.
  static Future<String> resetDefaultFileManager() async {
    if (!Platform.isLinux) return 'unsupported';
    try {
      await File(_fmServiceFile).delete();
    } catch (_) {}
    for (final fm in [
      'org.gnome.Nautilus.desktop',
      'nautilus.desktop',
      'org.kde.dolphin.desktop',
      'thunar.desktop',
      'nemo.desktop',
      'pcmanfm.desktop',
    ]) {
      for (final d in [
        '/usr/share/applications',
        '/usr/local/share/applications',
        '/var/lib/flatpak/exports/share/applications',
      ]) {
        if (await File(p.join(d, fm)).exists()) {
          await _tryProcess('xdg-mime', [
            'default',
            fm,
            'inode/directory',
            'application/x-gnome-saved-search',
          ]);
          return fm;
        }
      }
    }
    return 'none';
  }

  // ------------------------------------------------ Desktop-Integration

  static const appId = 'de.tafkardarso.Dateinacht';

  /// App-ID bis Version 0.4 (damals VerzeichnisOpus).
  static const _legacyId = 'de.verzeichnisopus.VerzeichnisOpus';

  /// Umstieg von 0.4: War die App unter altem Namen Standard-Dateimanager,
  /// übernimmt der neue Eintrag die Rolle. Alte Starter im Benutzerordner
  /// werden entfernt, wenn die App sie selbst angelegt hatte.
  static Future<void> migrateLegacyDesktop() async {
    if (!Platform.isLinux) return;
    try {
      if (await _defaultForFolders() == '$_legacyId.desktop') {
        await makeDefaultFileManager();
      }
      final data =
          Platform.environment['XDG_DATA_HOME'] ??
          p.join(Fs.home(), '.local', 'share');
      final old = File(p.join(data, 'applications', '$_legacyId.desktop'));
      if (!await old.exists()) return;
      final text = await old.readAsString();
      if (!text.contains('X-VerzeichnisOpus-Auto=true') &&
          !text.contains(p.join(data, 'verzeichnisopus'))) {
        return; // von Hand angelegt
      }
      await old.delete();
      for (final size in ['48x48', '128x128', '256x256', '512x512']) {
        await _drop(p.join(data, 'icons/hicolor', size, 'apps/$_legacyId.png'));
      }
      await _drop(p.join(data, 'icons/hicolor/scalable/apps/$_legacyId.svg'));
      await _drop(
        p.join(data, 'icons/hicolor/symbolic/apps/$_legacyId-symbolic.svg'),
      );
    } catch (_) {}
  }

  static Future<void> _drop(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  /// Linux: Läuft Dateinacht als AppImage oder aus dem tar.gz, gibt es
  /// keine installierte .desktop-Datei. GNOME zeigt dann im Dock und in der
  /// Fensterübersicht nur ein Platzhalter-Icon, weil die Shell unter Wayland
  /// das Icon ausschließlich über die .desktop-Datei der App-ID findet.
  /// Diese Funktion legt .desktop-Datei und Icons unter ~/.local/share an
  /// (und aktualisiert sie, wenn das Programm verschoben wurde). Ein
  /// installiertes Paket (.deb, /usr/share) hat Vorrang und bleibt unberührt.
  static Future<void> ensureDesktopIntegration() async {
    if (!Platform.isLinux) return;
    try {
      final env = Platform.environment;
      final home = Fs.home();
      final dataHome = env['XDG_DATA_HOME'] ?? p.join(home, '.local', 'share');
      final own = File(p.join(dataHome, 'applications', '$appId.desktop'));
      final dirs = (env['XDG_DATA_DIRS'] ?? '/usr/local/share:/usr/share')
          .split(':')
          .where((d) => d.isNotEmpty);
      for (final d in dirs) {
        if (await File(p.join(d, 'applications', '$appId.desktop')).exists()) {
          return; // vom Paket installiert
        }
      }
      // Programm, das gestartet werden soll: AppImage-Datei oder Binärdatei
      final exe = env['APPIMAGE'] ?? Platform.resolvedExecutable;
      if (await own.exists()) {
        final old = await own.readAsString();
        if (!old.contains('X-Dateinacht-Auto=true') ||
            old.contains('Exec="$exe"')) {
          return; // selbst angelegt und aktuell, oder vom Benutzer gepflegt
        }
      }
      // Icons aus den Flutter-Assets kopieren
      final assets = p.join(
        p.dirname(Platform.resolvedExecutable),
        'data',
        'flutter_assets',
        'assets',
        'icon',
        'hicolor',
      );
      final icons = p.join(dataHome, 'icons', 'hicolor');
      Future<void> put(String src, String size, String name) async {
        final f = File(p.join(assets, src));
        if (!await f.exists()) return;
        final dir = Directory(p.join(icons, size, 'apps'));
        await dir.create(recursive: true);
        await f.copy(p.join(dir.path, name));
      }

      for (final s in [48, 128, 256, 512]) {
        await put('$s.png', '${s}x$s', '$appId.png');
      }
      await put('scalable.svg', 'scalable', '$appId.svg');
      await put('symbolic.svg', 'symbolic', '$appId-symbolic.svg');
      final q = '"$exe"';
      await own.parent.create(recursive: true);
      await own.writeAsString('''
[Desktop Entry]
Type=Application
Name=Dateinacht
GenericName=Dateimanager
GenericName[en]=File Manager
Comment=Moderner Datei-Explorer mit Tabs, Netzwerk- und Cloud-Laufwerken
Comment[en]=Modern file explorer with tabs, network and cloud drives
Exec=$q %U
TryExec=$exe
Icon=$appId
Terminal=false
StartupNotify=true
StartupWMClass=$appId
Categories=System;FileTools;FileManager;GTK;
MimeType=inode/directory;x-scheme-handler/smb;x-scheme-handler/sftp;
Keywords=files;dateien;explorer;network;netzwerk;nas;cloud;
Actions=new-window;network;
X-Dateinacht-Auto=true

[Desktop Action new-window]
Name=Neues Fenster
Name[en]=New Window
Exec=$q

[Desktop Action network]
Name=Netzwerk durchsuchen
Name[en]=Browse Network
Exec=$q --open network
''');
      // Menü-Cache auffrischen (GNOME bemerkt neue Dateien auch so)
      await _tryProcess('update-desktop-database', [own.parent.path]);
    } catch (_) {
      // Integration ist eine Annehmlichkeit, nie ein Startfehler
    }
  }

  // ---------------------------------------------------------- Fenster (Linux)

  static Future<void> windowAction(String action) async {
    try {
      await _channel.invokeMethod(action);
    } catch (_) {}
  }

  static void onOpenRequest(void Function(List<String> paths) handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') {
        final list = (call.arguments as List).map((e) => '$e').toList();
        handler(list.map(pathFromArg).toList());
      }
      return null;
    });
    if (Platform.isLinux) {
      // Ordner nachreichen, die per D-Bus kamen, bevor wir bereit waren
      _channel.invokeMethod('ready').catchError((_) => null);
    }
  }

  /// Wandelt „file:///…“-URIs (z. B. von xdg-open) in Pfade um.
  static String pathFromArg(String a) {
    if (a.startsWith('file://')) {
      try {
        return Uri.parse(a).toFilePath();
      } catch (_) {}
    }
    return a;
  }

  /// Freier Speicher eines Laufwerks (Bytes) – Unix über df.
  static Future<(int total, int free)?> diskUsage(String path) async {
    if (Platform.isWindows || isMobile) return null;
    final out = await _run('df', ['-Pk', path]);
    if (out == null) return null;
    final lines = const LineSplitter().convert(out);
    if (lines.length < 2) return null;
    final cols = lines.last.split(RegExp(r'\s+'));
    if (cols.length < 4) return null;
    final total = int.tryParse(cols[1]), avail = int.tryParse(cols[3]);
    if (total == null || avail == null) return null;
    return (total * 1024, avail * 1024);
  }
}
