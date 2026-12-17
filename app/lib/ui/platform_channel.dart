/// Android: Zugriff auf alle Dateien (MANAGE_EXTERNAL_STORAGE) anfragen.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../state/app_state.dart';
import 'dialogs.dart';

const _channel = MethodChannel('verzeichnisopus/platform');

Future<void> ensureAndroidStoragePermission(
  BuildContext context,
  AppState app,
) async {
  try {
    final ok = await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? true;
    if (ok || !context.mounted) return;
    if (await confirm(context, app.theme, 'Android', t('storagePermission'))) {
      await _channel.invokeMethod('requestAllFilesAccess');
      await Future<void>.delayed(const Duration(seconds: 1));
      await app.refreshAll();
    }
  } on MissingPluginException {
    // Nicht verfügbar (z. B. ältere Builds)
  } catch (_) {}
}
