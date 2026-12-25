/// Einstellungen mit Theme-Galerie.
library;

import 'dart:convert';

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/config.dart';
import '../models/themes.dart';
import '../services/cloud.dart';
import '../services/system.dart';
import '../services/update.dart';
import '../state/app_state.dart';
import 'dialogs.dart';
import 'effects.dart';
import 'modern/connect_dialogs.dart';
import 'modern/widgets.dart';
import 'night_icon.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, CloudService.instance]),
      builder: (context, _) {
        final th = app.theme;
        final c = app.config;
        return Scaffold(
          backgroundColor: th.background,
          body: NightBackground(
            theme: th,
            child: Stack(
              children: [
                SafeArea(
                  child: Column(
                    children: [
                      _bar(context, th),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(8),
                          children: [
                            _section(th, t('layoutTitle'), [
                              _segment(
                                th,
                                t('layoutTitle'),
                                c.layout,
                                [
                                  ('modern', t('modernLayout')),
                                  ('classic', t('classicLayout')),
                                ],
                                (v) => app.updateConfig((c) => c.layout = v),
                                width: 220,
                              ),
                              if (c.modern) ...[
                                const SizedBox(height: 8),
                                _segment(
                                  th,
                                  t('appearanceTitle'),
                                  c.appearance,
                                  [
                                    (
                                      'tafkardarso',
                                      t('appearance_tafkardarso'),
                                    ),
                                    ('system', t('appearance_system')),
                                    ('light', t('appearance_light')),
                                    ('dark', t('appearance_dark')),
                                  ],
                                  (v) =>
                                      app.updateConfig((c) => c.appearance = v),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t('accentTitle'),
                                        style: nightText(th),
                                      ),
                                    ),
                                    _accentDot(
                                      th,
                                      'system',
                                      null,
                                      c.accent == 'system',
                                    ),
                                    for (final col
                                        in SystemService.gnomeAccents.values)
                                      _accentDot(
                                        th,
                                        '#${(col & 0xffffff).toRadixString(16).padLeft(6, '0')}',
                                        Color(col),
                                        c.accent.toLowerCase() ==
                                            '#${(col & 0xffffff).toRadixString(16).padLeft(6, '0')}',
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                _switch(
                                  th,
                                  t('sidebar'),
                                  c.showSidebar,
                                  (v) => app.updateConfig(
                                    (c) => c.showSidebar = v,
                                  ),
                                ),
                                _switch(
                                  th,
                                  t('showToolbar'),
                                  c.showToolbar,
                                  (v) => app.updateConfig(
                                    (c) => c.showToolbar = v,
                                  ),
                                ),
                                _switch(
                                  th,
                                  t('splitView'),
                                  c.dualPane,
                                  (v) =>
                                      app.updateConfig((c) => c.dualPane = v),
                                ),
                                _switch(
                                  th,
                                  t('showButtons'),
                                  c.showButtonBank,
                                  (v) => app.updateConfig(
                                    (c) => c.showButtonBank = v,
                                  ),
                                ),
                                _switch(
                                  th,
                                  t('viewGrid'),
                                  c.gridView,
                                  (v) =>
                                      app.updateConfig((c) => c.gridView = v),
                                ),
                                _switch(
                                  th,
                                  t('singleClick'),
                                  c.singleClick,
                                  (v) => app.updateConfig(
                                    (c) => c.singleClick = v,
                                  ),
                                ),
                                _slider(
                                  th,
                                  t('iconSizeTitle'),
                                  c.iconSize,
                                  48,
                                  256,
                                  (v) => app.updateConfig(
                                    (c) => c.iconSize = v.roundToDouble(),
                                  ),
                                  valueLabel: '${c.iconSize.round()} px',
                                ),
                              ],
                            ]),
                            if (SystemService.isDesktop)
                              _section(th, t('integrationTitle'), [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t('defaultFm'),
                                        style: nightText(th),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 200,
                                      child: NightButton(
                                        theme: th,
                                        label: t('apply'),
                                        icon: Icons.folder_special_rounded,
                                        onTap: () async {
                                          final r =
                                              await SystemService.makeDefaultFileManager();
                                          if (context.mounted) {
                                            _snack(
                                              context,
                                              th,
                                              r == 'ok'
                                                  ? t('defaultFmDone')
                                                  : t('error', {'e': r}),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                if (Platform.isLinux) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          t('resetFm'),
                                          style: nightText(th),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 200,
                                        child: NightButton(
                                          theme: th,
                                          label: t('resetFmBtn'),
                                          icon: Icons.undo_rounded,
                                          onTap: () async {
                                            final r =
                                                await SystemService.resetDefaultFileManager();
                                            if (context.mounted) {
                                              _snack(
                                                context,
                                                th,
                                                t('resetFmDone', {'fm': r}),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ]),
                            _section(th, t('updTitle'), [
                              _switch(th, t('updAuto'), c.autoUpdate, (v) {
                                app.updateConfig((c) => c.autoUpdate = v);
                                v
                                    ? UpdateService.instance.start(
                                        enabled: true,
                                      )
                                    : UpdateService.instance.stop();
                              }),
                              const SizedBox(height: 6),
                              ListenableBuilder(
                                listenable: UpdateService.instance,
                                builder: (context, _) =>
                                    _updateRow(context, th),
                              ),
                            ]),
                            _section(th, t('cloudTitle'), [
                              for (final a in CloudService.instance.accounts)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      NightIcon(
                                        a.provider == CloudProvider.onedrive
                                            ? Icons.cloud_rounded
                                            : Icons.add_to_drive_rounded,
                                        color:
                                            a.provider == CloudProvider.onedrive
                                            ? const Color(0xff0078d4)
                                            : const Color(0xff1fa463),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          '${a.provider == CloudProvider.onedrive ? 'OneDrive' : 'Google Drive'} · ${a.name}',
                                          style: nightText(th),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 160,
                                        child: NightButton(
                                          theme: th,
                                          label: t('removeAccount'),
                                          onTap: () =>
                                              CloudService.instance.remove(a),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: 260,
                                  child: NightButton(
                                    theme: th,
                                    label: t('addCloud'),
                                    icon: Icons.add_rounded,
                                    onTap: () =>
                                        showAddCloudDialog(context, app),
                                  ),
                                ),
                              ),
                            ]),
                            _section(
                              th,
                              c.modern
                                  ? '${t('sectionLook')} – ${t('classicLayout')}'
                                  : t('sectionLook'),
                              [
                                Text(
                                  t('theme'),
                                  style: nightText(
                                    th,
                                    size: 13,
                                    color: th.accent,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final x in Themes.all)
                                      _themeCard(
                                        x,
                                        x.id == c.themeId,
                                        () => app.updateConfig(
                                          (c) => c.themeId = x.id,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _switch(
                                  th,
                                  t('crt'),
                                  c.crtEffect,
                                  (v) =>
                                      app.updateConfig((c) => c.crtEffect = v),
                                ),
                                if (c.crtEffect)
                                  _slider(
                                    th,
                                    t('crtIntensity'),
                                    c.crtIntensity,
                                    0.05,
                                    1,
                                    (v) => app.updateConfig(
                                      (c) => c.crtIntensity = v,
                                    ),
                                  ),
                                _slider(
                                  th,
                                  t('uiScale'),
                                  c.uiScale,
                                  0.8,
                                  1.8,
                                  (v) => app.updateConfig((c) => c.uiScale = v),
                                  valueLabel: '${(c.uiScale * 100).round()} %',
                                ),
                                _slider(
                                  th,
                                  t('buttonHeight'),
                                  c.buttonHeight,
                                  22,
                                  60,
                                  (v) => app.updateConfig(
                                    (c) => c.buttonHeight = v,
                                  ),
                                  valueLabel: '${c.buttonHeight.round()} px',
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t('language'),
                                        style: nightText(th),
                                      ),
                                    ),
                                    for (final (code, name) in [
                                      ('de', 'Deutsch'),
                                      ('en', 'English'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(left: 6),
                                        child: SizedBox(
                                          width: 110,
                                          child: NightButton(
                                            theme: th,
                                            label: name,
                                            bg: c.language == code
                                                ? th.accent
                                                : null,
                                            fg: c.language == code
                                                ? (th.accent.computeLuminance() >
                                                          .45
                                                      ? Colors.black
                                                      : Colors.white)
                                                : null,
                                            onTap: () => app.updateConfig(
                                              (c) => c.language = code,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            _section(th, t('sectionLister'), [
                              _switch(
                                th,
                                t('showHidden'),
                                c.showHidden,
                                (v) =>
                                    app.updateConfig((c) => c.showHidden = v),
                              ),
                              _switch(
                                th,
                                t('dirsFirst'),
                                c.dirsFirst,
                                (v) => app.updateConfig((c) => c.dirsFirst = v),
                              ),
                              _switch(
                                th,
                                t('colSize'),
                                c.showSizeColumn,
                                (v) => app.updateConfig(
                                  (c) => c.showSizeColumn = v,
                                ),
                              ),
                              _switch(
                                th,
                                t('colDate'),
                                c.showDateColumn,
                                (v) => app.updateConfig(
                                  (c) => c.showDateColumn = v,
                                ),
                              ),
                              _switch(
                                th,
                                t('doubleClick'),
                                c.doubleClickOpen,
                                (v) => app.updateConfig(
                                  (c) => c.doubleClickOpen = v,
                                ),
                              ),
                            ]),
                            _section(th, t('sectionBehaviour'), [
                              _switch(
                                th,
                                t('confirmDeleteOpt'),
                                c.confirmDelete,
                                (v) => app.updateConfig(
                                  (c) => c.confirmDelete = v,
                                ),
                              ),
                              _switch(
                                th,
                                t('confirmOverwriteOpt'),
                                c.confirmOverwrite,
                                (v) => app.updateConfig(
                                  (c) => c.confirmOverwrite = v,
                                ),
                              ),
                              _switch(
                                th,
                                t('rememberPaths'),
                                c.rememberPaths,
                                (v) => app.updateConfig(
                                  (c) => c.rememberPaths = v,
                                ),
                              ),
                            ]),
                            _section(th, t('sectionData'), [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  SizedBox(
                                    width: 300,
                                    child: NightButton(
                                      theme: th,
                                      label: t('exportConfig'),
                                      icon: Icons.upload,
                                      onTap: () async {
                                        await Clipboard.setData(
                                          ClipboardData(
                                            text: const JsonEncoder.withIndent(
                                              '  ',
                                            ).convert(c.toJson()),
                                          ),
                                        );
                                        app.say(t('exported'));
                                        if (context.mounted) {
                                          _snack(context, th, t('exported'));
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: 300,
                                    child: NightButton(
                                      theme: th,
                                      label: t('importConfig'),
                                      icon: Icons.download,
                                      onTap: () async {
                                        try {
                                          final data = await Clipboard.getData(
                                            Clipboard.kTextPlain,
                                          );
                                          final cfg = AppConfig.fromJson(
                                            jsonDecode(data?.text ?? '')
                                                as Map<String, dynamic>,
                                          );
                                          app.replaceConfig(cfg);
                                          if (context.mounted) {
                                            _snack(context, th, t('imported'));
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            _snack(
                                              context,
                                              th,
                                              t('importFailed', {'e': e}),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: 300,
                                    child: NightButton(
                                      theme: th,
                                      label: t('resetConfig'),
                                      icon: Icons.restart_alt,
                                      bg: th.destColor,
                                      fg: Colors.white,
                                      onTap: () async {
                                        if (await confirm(
                                          context,
                                          th,
                                          t('resetConfig'),
                                          t('resetAsk'),
                                        )) {
                                          app.replaceConfig(AppConfig());
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.crtEffect)
                  Positioned.fill(child: CrtOverlay(intensity: c.crtIntensity)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _snack(BuildContext context, NightTheme th, String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m, style: nightText(th, color: Colors.white)),
          backgroundColor: th.accent.withValues(alpha: .9),
        ),
      );

  Widget _bar(BuildContext context, NightTheme th) => windowDrag(
    Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(4),
      decoration: nightFrame(th),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: NightButton(
              theme: th,
              label: '',
              icon: Icons.arrow_back,
              onTap: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t('settings'),
              style: nightText(th, size: 18, weight: FontWeight.bold),
            ),
          ),
          WindowButtons(theme: th, layout: app.look.buttonLayout),
        ],
      ),
    ),
  );

  Widget _section(NightTheme th, String title, List<Widget> children) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: nightFrame(th),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: nightText(
                th,
                size: 14,
                color: th.accent,
                weight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      );

  Widget _segment(
    NightTheme th,
    String label,
    String value,
    List<(String, String)> options,
    ValueChanged<String> on, {
    double width = 150,
  }) => Row(
    children: [
      Expanded(child: Text(label, style: nightText(th))),
      for (final (k, name) in options)
        Padding(
          padding: const EdgeInsets.only(left: 6),
          child: SizedBox(
            width: width,
            child: NightButton(
              theme: th,
              label: name,
              bg: value == k ? th.accent : null,
              fg: value == k
                  ? (th.accent.computeLuminance() > .45
                        ? Colors.black
                        : Colors.white)
                  : null,
              onTap: () => on(k),
            ),
          ),
        ),
    ],
  );

  Widget _accentDot(NightTheme th, String value, Color? color, bool active) =>
      Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Tooltip(
          message: color == null ? t('accentSystem') : value,
          child: GestureDetector(
            onTap: () => app.updateConfig((c) => c.accent = value),
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                gradient: color == null
                    ? const SweepGradient(
                        colors: [
                          Color(0xff3584e4),
                          Color(0xff3a944a),
                          Color(0xffc88800),
                          Color(0xffe62d42),
                          Color(0xff9141ac),
                          Color(0xff3584e4),
                        ],
                      )
                    : null,
                border: Border.all(
                  color: active ? th.listFg : Colors.transparent,
                  width: 2.5,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _updateRow(BuildContext context, NightTheme th) {
    final u = UpdateService.instance;
    final av = u.available;
    final busy =
        u.state == UpdateState.checking ||
        u.state == UpdateState.downloading ||
        u.state == UpdateState.installing;
    final last = u.lastCheck;
    final status = [
      t('updCurrent', {'v': UpdateService.current}),
      if (av != null) ...[
        if (u.state != UpdateState.ready) t('updAvailable', {'v': av.version}),
      ] else if (last != null)
        t('updLatest', {
          't':
              '${last.hour.toString().padLeft(2, '0')}:'
              '${last.minute.toString().padLeft(2, '0')}',
        }),
      if (u.message != null) u.message!,
      if (u.progress != null) '${(u.progress! * 100).round()} %',
    ].join(' · ');
    final ready = u.state == UpdateState.ready;
    return Row(
      children: [
        Expanded(child: Text(status, style: nightText(th))),
        SizedBox(
          width: 200,
          child: NightButton(
            theme: th,
            label: ready ? t('updInstall') : t('updCheck'),
            icon: ready
                ? Icons.system_update_alt_rounded
                : Icons.refresh_rounded,
            onTap: busy
                ? null
                : () async {
                    if (ready) {
                      final e = await u.install();
                      if (e != null && context.mounted) {
                        _snack(context, th, t('error', {'e': e}));
                      }
                    } else {
                      await u.checkAndPrepare(manual: true);
                    }
                  },
          ),
        ),
      ],
    );
  }

  Widget _switch(NightTheme th, String label, bool v, ValueChanged<bool> on) =>
      InkWell(
        onTap: () => on(!v),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(label, style: nightText(th))),
              Switch(
                value: v,
                onChanged: on,
                activeThumbColor: th.accent,
                activeTrackColor: th.accent.withValues(alpha: .4),
              ),
            ],
          ),
        ),
      );

  Widget _slider(
    NightTheme th,
    String label,
    double v,
    double min,
    double max,
    ValueChanged<double> on, {
    String? valueLabel,
  }) => Row(
    children: [
      Expanded(flex: 2, child: Text(label, style: nightText(th))),
      Expanded(
        flex: 3,
        child: Slider(
          value: v.clamp(min, max),
          min: min,
          max: max,
          onChanged: on,
          activeColor: th.accent,
        ),
      ),
      SizedBox(
        width: 64,
        child: Text(valueLabel ?? '', style: nightText(th, size: 12)),
      ),
    ],
  );

  Widget _themeCard(NightTheme x, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 170,
        height: 112,
        decoration: BoxDecoration(
          border: Border.all(
            color: active ? x.accent : Colors.white24,
            width: active ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: NightBackground(
          theme: x,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  x.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: nightText(
                    x,
                    size: 12,
                    weight: FontWeight.bold,
                    color: x.listFg,
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Row(
                    children: [
                      for (final src in [true, false])
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.all(1.5),
                            decoration: nightFrame(
                              x,
                              fill: x.listBg,
                              recessed: true,
                              highlight: src,
                            ),
                            padding: const EdgeInsets.all(3),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 5,
                                  width: 26,
                                  color: src ? x.srcColor : x.destColor,
                                ),
                                const SizedBox(height: 3),
                                Container(height: 4, width: 40, color: x.dirFg),
                                const SizedBox(height: 2),
                                Container(height: 4, width: 34, color: x.selBg),
                                const SizedBox(height: 2),
                                Container(
                                  height: 4,
                                  width: 44,
                                  color: x.listFg.withValues(alpha: .7),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    for (final col in [
                      x.accent,
                      x.buttonBg,
                      x.srcColor,
                      x.destColor,
                    ])
                      Expanded(
                        child: Container(
                          height: 10,
                          margin: const EdgeInsets.all(1),
                          decoration: nightFrame(x, fill: col),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
