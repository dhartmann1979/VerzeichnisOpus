/// Einstellungen mit Theme-Galerie.
library;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/config.dart';
import '../models/themes.dart';
import '../state/app_state.dart';
import 'dialogs.dart';
import 'effects.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final th = app.theme;
        final c = app.config;
        return Scaffold(
          backgroundColor: th.background,
          body: OpusBackground(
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
                            _section(th, t('sectionLook'), [
                              Text(
                                t('theme'),
                                style: opusText(th, size: 13, color: th.accent),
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
                                (v) => app.updateConfig((c) => c.crtEffect = v),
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
                                (v) =>
                                    app.updateConfig((c) => c.buttonHeight = v),
                                valueLabel: '${c.buttonHeight.round()} px',
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      t('language'),
                                      style: opusText(th),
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
                                        child: OpusButton(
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
                            ]),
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
                                    child: OpusButton(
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
                                    child: OpusButton(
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
                                    child: OpusButton(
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

  void _snack(BuildContext context, OpusTheme th, String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m, style: opusText(th, color: Colors.white)),
          backgroundColor: th.accent.withValues(alpha: .9),
        ),
      );

  Widget _bar(BuildContext context, OpusTheme th) => Container(
    margin: const EdgeInsets.all(4),
    padding: const EdgeInsets.all(4),
    decoration: opusFrame(th),
    child: Row(
      children: [
        SizedBox(
          width: 40,
          child: OpusButton(
            theme: th,
            label: '',
            icon: Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          t('settings'),
          style: opusText(th, size: 18, weight: FontWeight.bold),
        ),
      ],
    ),
  );

  Widget _section(OpusTheme th, String title, List<Widget> children) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: opusFrame(th),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: opusText(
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

  Widget _switch(OpusTheme th, String label, bool v, ValueChanged<bool> on) =>
      InkWell(
        onTap: () => on(!v),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(label, style: opusText(th))),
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
    OpusTheme th,
    String label,
    double v,
    double min,
    double max,
    ValueChanged<double> on, {
    String? valueLabel,
  }) => Row(
    children: [
      Expanded(flex: 2, child: Text(label, style: opusText(th))),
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
        child: Text(valueLabel ?? '', style: opusText(th, size: 12)),
      ),
    ],
  );

  Widget _themeCard(OpusTheme x, bool active, VoidCallback onTap) {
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
        child: OpusBackground(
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
                  style: opusText(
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
                            decoration: opusFrame(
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
                          decoration: opusFrame(x, fill: col),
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
