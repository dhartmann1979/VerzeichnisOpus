/// Dialoge: Mit Server verbinden, Anmeldedaten, Cloud-Konto hinzufügen.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n.dart';
import '../../models/themes.dart';
import '../../services/cloud.dart';
import '../../services/system.dart';
import '../../services/vfs.dart';
import '../../state/app_state.dart';
import '../dialogs.dart';
import '../effects.dart';
import '../night_icon.dart';

const _protocols = [
  ('smb', 'SMB / Windows', 'smb://nas/daten'),
  ('sftp', 'SFTP / SSH', 'sftp://benutzer@server/'),
  ('ftp', 'FTP', 'ftp://server/'),
  ('davs', 'WebDAV', 'davs://cloud.example.de/remote.php/dav/files/ich/'),
  ('nfs', 'NFS', 'nfs://nas/volume1/daten'),
];

Future<void> showConnectDialog(
  BuildContext context,
  AppState app, {
  String initial = '',
  required Future<void> Function(String url) open,
}) async {
  final th = app.theme;
  final c = TextEditingController(text: initial);
  var save = false;
  final url = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final scheme = Uri.tryParse(c.text)?.scheme ?? '';
        return NightDialog(
          theme: th,
          title: t('connectServer'),
          width: 560,
          actions: [
            dlgButton(th, t('cancel'), () => Navigator.pop(ctx)),
            dlgButton(
              th,
              t('connect'),
              () => Navigator.pop(ctx, c.text.trim()),
              primary: true,
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (s, label, example) in _protocols)
                    ChoiceChip(
                      label: Text(label, style: nightText(th, size: 12.5)),
                      selected: scheme == s,
                      showCheckmark: false,
                      selectedColor: th.accent.withValues(alpha: 0.25),
                      backgroundColor: th.buttonBg,
                      side: BorderSide.none,
                      shape: th.chip,
                      onSelected: (_) => setState(() {
                        c.text = example;
                        c.selection = TextSelection(
                          baseOffset: s.length + 3,
                          extentOffset: example.length,
                        );
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: c,
                autofocus: true,
                style: nightText(th),
                decoration: fieldDecoration(
                  th,
                  t('serverAddress'),
                  icon: Icons.dns_rounded,
                  hint: 'smb://nas/daten',
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              ),
              const SizedBox(height: 8),
              Text(
                t('connectHint'),
                style: nightText(
                  th,
                  size: 12,
                  color: th.listFg.withValues(alpha: 0.6),
                ),
              ),
              CheckboxListTile(
                value: save,
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: th.accent,
                title: Text(t('saveServer'), style: nightText(th, size: 13)),
                onChanged: (v) => setState(() => save = v ?? false),
              ),
              if (app.config.servers.isNotEmpty) ...[
                Text(
                  t('savedServers'),
                  style: nightText(
                    th,
                    size: 12,
                    weight: FontWeight.w700,
                    color: th.listFg.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                for (final s in app.config.servers.take(6))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: NightIcon(
                      Icons.bookmark_rounded,
                      size: 18,
                      color: th.accent,
                    ),
                    title: Text(s, style: nightText(th, size: 13)),
                    onTap: () => Navigator.pop(ctx, s),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
  if (url == null || url.isEmpty) return;
  var full = url;
  if (!full.contains('://')) {
    full = full.startsWith(r'\\')
        ? 'smb://${full.substring(2).replaceAll(r'\', '/')}'
        : 'smb://$full';
  }
  if (save) {
    app.updateConfig(
      (cfg) => cfg.servers = [...cfg.servers.where((s) => s != full), full],
    );
  }
  await open(full);
}

/// Fragt Benutzer, Domäne und Passwort für eine Netzwerkadresse ab.
Future<Credentials?> askCredentials(
  BuildContext context,
  NightTheme th,
  String url,
  String? error,
) {
  final u = Uri.tryParse(url);
  final user = TextEditingController(text: u?.userInfo ?? '');
  final domain = TextEditingController(text: 'WORKGROUP');
  final pass = TextEditingController();
  final smb = u?.scheme == 'smb';
  Credentials result() =>
      (user: user.text.trim(), domain: domain.text.trim(), password: pass.text);
  return showDialog<Credentials>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: t('loginTitle'),
      width: 440,
      actions: [
        dlgButton(th, t('cancel'), () => Navigator.pop(ctx)),
        dlgButton(
          th,
          t('connect'),
          () => Navigator.pop(ctx, result()),
          primary: true,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NightIcon(Icons.lock_person_rounded, size: 44, color: th.accent),
          const SizedBox(height: 8),
          Text(
            t('loginFor', {'url': url}),
            textAlign: TextAlign.center,
            style: nightText(th, size: 13),
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: nightText(th, size: 12, color: th.danger),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: user,
            autofocus: true,
            style: nightText(th),
            decoration: fieldDecoration(
              th,
              t('username'),
              icon: Icons.person_rounded,
            ),
          ),
          if (smb) ...[
            const SizedBox(height: 10),
            TextField(
              controller: domain,
              style: nightText(th),
              decoration: fieldDecoration(
                th,
                t('domainOrWorkgroup'),
                icon: Icons.domain_rounded,
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: pass,
            obscureText: true,
            style: nightText(th),
            decoration: fieldDecoration(
              th,
              t('password'),
              icon: Icons.key_rounded,
            ),
            onSubmitted: (_) => Navigator.pop(ctx, result()),
          ),
        ],
      ),
    ),
  );
}

/// Cloud-Konto (OneDrive oder Google Drive) hinzufügen.
Future<CloudAccount?> showAddCloudDialog(
  BuildContext context,
  AppState app,
) async {
  final th = app.theme;
  final provider = await showDialog<CloudProvider>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: t('addCloud'),
      width: 520,
      actions: [dlgButton(th, t('cancel'), () => Navigator.pop(ctx))],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('addCloudText'), style: nightText(th, size: 13)),
          const SizedBox(height: 14),
          for (final (pv, label, icon, color) in [
            (
              CloudProvider.onedrive,
              'Microsoft OneDrive',
              Icons.cloud_rounded,
              const Color(0xff0078d4),
            ),
            (
              CloudProvider.gdrive,
              'Google Drive',
              Icons.add_to_drive_rounded,
              const Color(0xff1fa463),
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: th.buttonBg,
                borderRadius: th.round(12),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: th.round(12)),
                  leading: NightIcon(icon, color: color, size: 30),
                  title: Text(
                    label,
                    style: nightText(th, size: 15, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    pv == CloudProvider.onedrive ? t('odHint') : t('gdHint'),
                    style: nightText(
                      th,
                      size: 12,
                      color: th.listFg.withValues(alpha: 0.6),
                    ),
                  ),
                  trailing: NightIcon(
                    Icons.chevron_right_rounded,
                    color: th.listFg,
                  ),
                  onTap: () => Navigator.pop(ctx, pv),
                ),
              ),
            ),
          if (Platform.isLinux)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: th.buttonBg,
                borderRadius: th.round(12),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: th.round(12)),
                  leading: NightIcon(
                    Icons.manage_accounts_rounded,
                    color: th.accent,
                    size: 30,
                  ),
                  title: Text(
                    t('goaTitle'),
                    style: nightText(th, size: 15, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    t('goaHint'),
                    style: nightText(
                      th,
                      size: 12,
                      color: th.listFg.withValues(alpha: 0.6),
                    ),
                  ),
                  trailing: NightIcon(
                    Icons.open_in_new_rounded,
                    color: th.listFg,
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openGoaSettings();
                  },
                ),
              ),
            ),
        ],
      ),
    ),
  );
  if (provider == null || !context.mounted) return null;
  final id = TextEditingController(
    text: provider == CloudProvider.onedrive
        ? _or(app.config.msClientId, kMsClientId)
        : _or(app.config.googleClientId, kGoogleClientId),
  );
  final secret = TextEditingController(
    text: _or(app.config.googleClientSecret, kGoogleClientSecret),
  );
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => NightDialog(
      theme: th,
      title: provider == CloudProvider.onedrive ? 'OneDrive' : 'Google Drive',
      width: 540,
      actions: [
        dlgButton(
          th,
          t('help'),
          () => SystemService.openUrl(
            'https://github.com/dhartmann1979/VerzeichnisOpus/blob/main/docs/CLOUD.md',
          ),
        ),
        dlgButton(th, t('cancel'), () => Navigator.pop(ctx)),
        dlgButton(
          th,
          t('signIn'),
          () => Navigator.pop(ctx, true),
          primary: true,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            provider == CloudProvider.onedrive
                ? t('odClientText')
                : t('gdClientText'),
            style: nightText(th, size: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: id,
            style: nightText(th, size: 13),
            decoration: fieldDecoration(
              th,
              t('clientId'),
              icon: Icons.badge_rounded,
            ),
          ),
          if (provider == CloudProvider.gdrive) ...[
            const SizedBox(height: 10),
            TextField(
              controller: secret,
              style: nightText(th, size: 13),
              decoration: fieldDecoration(
                th,
                t('clientSecret'),
                icon: Icons.key_rounded,
              ),
            ),
          ],
        ],
      ),
    ),
  );
  if (ok != true || id.text.trim().isEmpty || !context.mounted) return null;
  final cs = CloudService.instance;
  app.updateConfig((c) {
    if (provider == CloudProvider.onedrive) {
      c.msClientId = id.text.trim();
    } else {
      c.googleClientId = id.text.trim();
      c.googleClientSecret = secret.text.trim();
    }
  });
  try {
    if (provider == CloudProvider.gdrive) {
      app.say(t('browserLogin'));
      final a = await cs.googleLogin(
        id.text.trim(),
        secret.text.trim(),
        SystemService.openUrl,
      );
      app.say(t('cloudAdded', {'name': a.name}));
      return a;
    }
    final dc = await cs.oneDriveStart(id.text.trim());
    if (!context.mounted) return null;
    var cancelled = false;
    final nav = Navigator.of(context);
    final waiting = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => NightDialog(
        theme: th,
        title: t('odDeviceTitle'),
        width: 480,
        actions: [
          dlgButton(th, t('cancel'), () {
            cancelled = true;
            Navigator.pop(ctx);
          }),
          dlgButton(
            th,
            t('openBrowser'),
            () => SystemService.openUrl(dc.verificationUri),
            primary: true,
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              t('odDeviceText', {'url': dc.verificationUri}),
              textAlign: TextAlign.center,
              style: nightText(th, size: 13),
            ),
            const SizedBox(height: 14),
            SelectableText(
              dc.userCode,
              style: nightText(
                th,
                size: 32,
                weight: FontWeight.w800,
                color: th.accent,
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: dc.userCode)),
              icon: const NightIcon(Icons.copy_rounded, size: 16),
              label: Text(t('copyCode')),
            ),
            const SizedBox(height: 6),
            const LinearProgressIndicator(minHeight: 3),
          ],
        ),
      ),
    );
    await Clipboard.setData(ClipboardData(text: dc.userCode));
    final a = await cs.oneDriveFinish(
      id.text.trim(),
      dc,
      cancelled: () => cancelled,
    );
    if (!cancelled) nav.pop();
    await waiting;
    app.say(t('cloudAdded', {'name': a.name}));
    return a;
  } catch (e) {
    app.say(t('error', {'e': e}));
    if (context.mounted) {
      await inform(
        context,
        th,
        t('addCloud'),
        Text('$e', style: nightText(th, size: 13)),
      );
    }
    return null;
  }
}

String _or(String a, String b) => a.isNotEmpty ? a : b;

/// Beim Bauen mitgegebene Client-IDs (`--dart-define`), z. B. aus den
/// Repository-Variablen im Release-Workflow. Leer = Benutzer trägt sie ein.
const kMsClientId = String.fromEnvironment('VO_MS_CLIENT_ID');
const kGoogleClientId = String.fromEnvironment('VO_GOOGLE_CLIENT_ID');
const kGoogleClientSecret = String.fromEnvironment('VO_GOOGLE_CLIENT_SECRET');

/// Öffnet die GNOME-Einstellungen für Online-Konten. Dort angelegte Konten
/// (Google, Microsoft 365, Nextcloud, WebDAV …) erscheinen automatisch in der
/// Seitenleiste unter „Cloud“.
Future<void> _openGoaSettings() async {
  for (final (exe, args) in [
    ('gnome-control-center', ['online-accounts']),
    ('gnome-online-accounts-gtk', <String>[]),
  ]) {
    try {
      await Process.start(exe, args, mode: ProcessStartMode.detached);
      return;
    } catch (_) {}
  }
}
