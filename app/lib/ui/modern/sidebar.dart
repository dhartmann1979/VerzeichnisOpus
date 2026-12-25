/// Seitenleiste: Orte, Laufwerke, Netzwerk, Cloud und Lesezeichen.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../i18n.dart';
import '../../models/themes.dart';
import '../../services/cloud.dart';
import '../../services/devices.dart';
import '../../services/fs.dart';
import '../../services/gio.dart';
import '../../services/system.dart';
import '../../services/recent.dart';
import '../../services/vfs.dart';
import '../../state/app_state.dart';
import '../effects.dart';
import 'actions.dart';
import 'connect_dialogs.dart';
import 'widgets.dart';
import '../night_icon.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({
    super.key,
    required this.app,
    required this.actions,
    this.onNavigate,
  });
  final AppState app;
  final FileActions actions;

  /// Wird nach einer Auswahl aufgerufen (z. B. um die Schublade zu schließen).
  final VoidCallback? onNavigate;

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  List<(String, String)> _dirs = [];
  List<(String, String)> _gtk = [];
  List<Device> _devices = [];
  List<(String, String, CloudProvider)> _sync = [];
  Timer? _timer;
  final _scroll = ScrollController();

  AppState get app => widget.app;
  NightTheme get th => app.theme;

  @override
  void initState() {
    super.initState();
    _load();
    if (SystemService.isDesktop) {
      _timer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _loadDevices(),
      );
    }
    CloudService.instance.addListener(_onCloud);
  }

  void _onCloud() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    CloudService.instance.removeListener(_onCloud);
    super.dispose();
  }

  Future<void> _load() async {
    final dirs = await SystemService.userDirs();
    final gtk = await SystemService.gtkBookmarks();
    final sync = await CloudService.syncFolders();
    if (!mounted) return;
    setState(() {
      _dirs = dirs;
      _gtk = gtk;
      _sync = sync;
    });
    await _loadDevices();
  }

  Future<void> _loadDevices() async {
    final d = await DeviceService.list();
    if (!mounted) return;
    Vfs.mountNames
      ..clear()
      ..addAll({
        for (final x in d)
          if (x.mountPoint != null && x.kind != DeviceKind.system)
            x.mountPoint!: x.name,
      });
    final key = d.map((x) => '${x.name}${x.mountPoint}${x.free}').join();
    if (key !=
        _devices.map((x) => '${x.name}${x.mountPoint}${x.free}').join()) {
      setState(() => _devices = d);
    }
  }

  Future<void> _go(String path) async {
    widget.onNavigate?.call();
    final l = app.src;
    await l.open(path);
    if (l.error != null) app.say(t('noAccess', {'e': l.error}));
  }

  static const _dirIcons = {
    'desktop': Icons.desktop_windows_rounded,
    'documents': Icons.description_rounded,
    'downloads': Icons.download_rounded,
    'pictures': Icons.image_rounded,
    'music': Icons.music_note_rounded,
    'videos': Icons.movie_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.panes[0], app.panes[1]]),
      builder: (context, _) {
        final current = app.src.path;
        final cloud = CloudService.instance.accounts;
        final trash = SystemService.trashDir();
        final children = <Widget>[
          if (RecentFiles.available)
            _item(Icons.schedule_rounded, t('recent'), Vfs.recent, current),
          _item(Icons.home_rounded, t('home'), Fs.home(), current),
          for (final (k, path) in _dirs)
            _item(_dirIcons[k] ?? Icons.folder_rounded, t(k), path, current),
          if (trash != null)
            _item(
              Icons.delete_rounded,
              t('trash'),
              trash,
              current,
              menu: [
                MenuItemDef(
                  t('emptyTrash'),
                  Icons.delete_sweep_rounded,
                  () async {
                    await SystemService.emptyTrash();
                    await app.refreshAll();
                  },
                  danger: true,
                ),
              ],
            ),
          _header(t('drives')),
          for (final d in _devices.where(
            (d) => d.kind != DeviceKind.network && d.kind != DeviceKind.cloud,
          ))
            _device(d, current),
          _header(t('network')),
          _item(Icons.lan_rounded, t('browseNetwork'), Vfs.network, current),
          for (final d in _devices.where((d) => d.kind == DeviceKind.network))
            _device(d, current),
          for (final s in app.config.servers)
            _item(
              Icons.dns_rounded,
              Uri.tryParse(s)?.host ?? s,
              s,
              current,
              subtitle: Uri.tryParse(s)?.scheme.toUpperCase(),
              menu: [
                MenuItemDef(
                  t('remove'),
                  Icons.close_rounded,
                  () => app.updateConfig(
                    (c) => c.servers = c.servers.where((x) => x != s).toList(),
                  ),
                ),
              ],
            ),
          _action(
            Icons.add_link_rounded,
            t('connectServer'),
            () => showConnectDialog(context, app, open: _go),
          ),
          _header(t('cloud')),
          for (final a in cloud)
            _item(
              a.provider == CloudProvider.onedrive
                  ? Icons.cloud_rounded
                  : Icons.add_to_drive_rounded,
              a.provider == CloudProvider.onedrive
                  ? 'OneDrive'
                  : 'Google Drive',
              a.root,
              current,
              subtitle: a.name,
              iconColor: a.provider == CloudProvider.onedrive
                  ? const Color(0xff0078d4)
                  : const Color(0xff1fa463),
              menu: [
                MenuItemDef(
                  t('removeAccount'),
                  Icons.logout_rounded,
                  () => CloudService.instance.remove(a),
                  danger: true,
                ),
              ],
            ),
          for (final (label, path, pv) in _sync)
            _item(
              pv == CloudProvider.onedrive
                  ? Icons.cloud_sync_rounded
                  : Icons.add_to_drive_rounded,
              label,
              path,
              current,
              subtitle: t('syncFolder'),
              iconColor: pv == CloudProvider.onedrive
                  ? const Color(0xff0078d4)
                  : const Color(0xff1fa463),
            ),
          for (final d in _devices.where((d) => d.kind == DeviceKind.cloud))
            _device(d, current),
          _action(
            Icons.add_circle_outline_rounded,
            t('addCloud'),
            () => showAddCloudDialog(context, app),
          ),
          if (_gtk.isNotEmpty || app.config.bookmarks.isNotEmpty)
            _header(t('bookmarks')),
          for (final (label, path) in _gtk)
            _item(Icons.bookmark_rounded, label, path, current),
          for (final b in app.config.bookmarks)
            _item(
              Icons.bookmark_rounded,
              Vfs.title(b, t),
              b,
              current,
              menu: [
                MenuItemDef(
                  t('removeBookmark'),
                  Icons.bookmark_remove_rounded,
                  () => app.updateConfig(
                    (c) =>
                        c.bookmarks = c.bookmarks.where((x) => x != b).toList(),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
        ];
        return Container(
          decoration: BoxDecoration(color: th.panel, gradient: th.sidebarGlow),
          child: Scrollbar(
            controller: _scroll,
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              children: children,
            ),
          ),
        );
      },
    );
  }

  Widget _header(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 16, 8, 4),
    child: Text(
      text,
      style: nightText(
        th,
        size: 12,
        weight: FontWeight.w700,
        color: th.listFg.withValues(alpha: 0.5),
      ),
    ),
  );

  bool _isCurrent(String path, String current) {
    if (path == current) return true;
    if (Vfs.isNetwork(path)) return Vfs.isNetwork(current);
    return false;
  }

  Widget _row({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    String? subtitle,
    Color? iconColor,
    Widget? trailing,
    Widget? below,
    List<MenuItemDef>? menu,
    String? dropPath,
  }) {
    Widget w = _SideRow(
      theme: th,
      icon: icon,
      label: label,
      subtitle: subtitle,
      selected: selected,
      iconColor: iconColor,
      trailing: trailing,
      below: below,
      onTap: onTap,
      onMenu: menu == null || menu.isEmpty
          ? null
          : (pos) => showAdwMenu(context, th, pos, menu),
    );
    if (dropPath != null &&
        !Vfs.isNetwork(dropPath) &&
        !Vfs.isRemoteUrl(dropPath)) {
      final inner = w;
      w = DragTarget<List<String>>(
        onWillAcceptWithDetails: (d) => !d.data.contains(dropPath),
        onAcceptWithDetails: (d) => widget.actions.transfer(
          context,
          d.data,
          dropPath,
          move: HardwareKeyboard.instance.isShiftPressed,
        ),
        builder: (_, cand, _) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: th.round(8),
            border: cand.isNotEmpty
                ? Border.all(color: th.accent, width: 2)
                : null,
          ),
          child: inner,
        ),
      );
    }
    return w;
  }

  Widget _item(
    IconData icon,
    String label,
    String path,
    String current, {
    String? subtitle,
    Color? iconColor,
    List<MenuItemDef>? menu,
  }) {
    return _row(
      icon: icon,
      label: label,
      subtitle: subtitle,
      iconColor: iconColor,
      selected: _isCurrent(path, current),
      onTap: () => _go(path),
      dropPath: path,
      menu: [
        MenuItemDef(t('openNewTab'), Icons.tab_rounded, () => app.newTab(path)),
        if (app.config.dualPane)
          MenuItemDef(
            t('openOtherPane'),
            Icons.vertical_split_rounded,
            () => app.panes[1 - app.source].current.open(path),
          ),
        ...?menu,
      ],
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) => _row(
    icon: icon,
    label: label,
    selected: false,
    onTap: onTap,
    iconColor: th.listFg.withValues(alpha: 0.55),
  );

  Widget _device(Device d, String current) {
    final icon = switch (d.kind) {
      DeviceKind.system => Icons.computer_rounded,
      DeviceKind.removable => Icons.usb_rounded,
      DeviceKind.optical => Icons.album_rounded,
      DeviceKind.network => Icons.folder_shared_rounded,
      DeviceKind.cloud => Icons.cloud_rounded,
      DeviceKind.phone =>
        d.fsType == 'afc'
            ? Icons.phone_iphone_rounded
            : Icons.smartphone_rounded,
      DeviceKind.camera => Icons.photo_camera_rounded,
      DeviceKind.archive => Icons.inventory_2_rounded,
      DeviceKind.disk => Icons.storage_rounded,
    };
    final iconColor = switch (d.fsType) {
      'google-drive' => const Color(0xff1fa463),
      'onedrive' => const Color(0xff0078d4),
      'dav' ||
      'davs' when d.kind == DeviceKind.cloud => const Color(0xff0082c9),
      _ => null,
    };
    final mp = d.mountPoint;
    final selected =
        mp != null &&
        (current == mp ||
            (mp != '/' &&
                mp != Fs.home() &&
                p.isWithin(mp, current) &&
                !p.isWithin(Fs.home(), current)));
    return _row(
      icon: icon,
      label: d.name,
      selected: selected,
      dropPath: mp,
      iconColor: iconColor,
      subtitle: d.total > 0
          ? t('freeOf', {
              'free': Fs.fmtSize(d.free),
              'total': Fs.fmtSize(d.total),
            })
          : d.gio != null && d.gio!.kind == GioKind.account
          ? [
              d.detail ?? t('goaAccount'),
              if (!d.mounted) t('notMounted'),
            ].join(' · ')
          : (d.mounted ? null : t('notMounted')),
      below: d.total > 0
          ? UsageBar(theme: th, value: d.usage, height: 3)
          : null,
      trailing: d.canEject && d.mounted
          ? AdwIconButton(
              theme: th,
              icon: Icons.eject_rounded,
              size: 26,
              iconSize: 16,
              tooltip: t('eject'),
              onTap: () => _eject(d),
            )
          : null,
      onTap: () async {
        if (!d.mounted) {
          try {
            final mpNew = await DeviceService.mount(d);
            await _loadDevices();
            if (mpNew != null) await _go(mpNew);
          } catch (e) {
            app.say(t('error', {'e': e}));
          }
          return;
        }
        await _go(mp!);
      },
      menu: [
        if (d.mounted)
          MenuItemDef(
            t('openNewTab'),
            Icons.tab_rounded,
            () => app.newTab(mp!),
          ),
        if (d.canEject && d.mounted)
          MenuItemDef(t('eject'), Icons.eject_rounded, () => _eject(d)),
        if (d.mounted)
          MenuItemDef(t('properties'), Icons.info_outline_rounded, () async {
            await app.src.open(mp!);
            if (mounted) await widget.actions.properties(context);
          }),
      ],
    );
  }

  Future<void> _eject(Device d) async {
    try {
      // Tabs, die auf dem Laufwerk stehen, nach Hause schicken
      for (final pn in app.panes) {
        for (final l in pn.tabs) {
          if (d.mountPoint != null &&
              (l.path == d.mountPoint || p.isWithin(d.mountPoint!, l.path))) {
            await l.open(Fs.home());
          }
        }
      }
      await DeviceService.eject(d);
      app.say(t('ejected', {'name': d.name}));
    } catch (e) {
      app.say(t('error', {'e': e}));
    }
    await _loadDevices();
  }
}

class _SideRow extends StatefulWidget {
  const _SideRow({
    required this.theme,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.iconColor,
    this.trailing,
    this.below,
    this.onMenu,
  });

  final NightTheme theme;
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  final Color? iconColor;
  final Widget? trailing;
  final Widget? below;
  final VoidCallback onTap;
  final void Function(Offset)? onMenu;

  @override
  State<_SideRow> createState() => _SideRowState();
}

class _SideRowState extends State<_SideRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    final bg = widget.selected
        ? th.listFg.withValues(alpha: th.dark ? 0.12 : 0.09)
        : _hover
        ? th.listFg.withValues(alpha: 0.05)
        : Colors.transparent;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onSecondaryTapUp: widget.onMenu == null
            ? null
            : (d) => widget.onMenu!(d.globalPosition),
        onLongPressStart:
            widget.onMenu == null || !(Platform.isAndroid || Platform.isIOS)
            ? null
            : (d) => widget.onMenu!(d.globalPosition),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 1),
          padding: EdgeInsets.fromLTRB(
            10,
            widget.below != null || widget.subtitle != null ? 6 : 8,
            6,
            widget.below != null || widget.subtitle != null ? 6 : 8,
          ),
          decoration: BoxDecoration(color: bg, borderRadius: th.round(8)),
          child: Row(
            children: [
              NightIcon(
                widget.icon,
                size: 18,
                color: widget.iconColor ?? th.listFg.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nightText(
                        th,
                        size: 13.5,
                        weight: widget.selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (widget.subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: nightText(
                            th,
                            size: 11,
                            color: th.listFg.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    if (widget.below != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, right: 4),
                        child: widget.below,
                      ),
                  ],
                ),
              ),
              ?widget.trailing,
            ],
          ),
        ),
      ),
    );
  }
}
