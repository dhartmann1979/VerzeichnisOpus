/// Netzwerk-Ansicht: Ergebnisse des Scanners nach Domäne, Arbeitsgruppe,
/// NAS und weiteren Geräten gruppiert, plus „Mit Server verbinden“.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n.dart';
import '../../models/themes.dart';
import '../../services/fs.dart';
import '../../services/network.dart';
import '../../services/system.dart';
import '../../state/app_state.dart';
import '../../state/lister.dart';
import '../effects.dart';
import 'connect_dialogs.dart';
import 'widgets.dart';
import '../night_icon.dart';

class NetworkView extends StatefulWidget {
  const NetworkView({
    super.key,
    required this.app,
    required this.lister,
    required this.pane,
  });
  final AppState app;
  final ListerState lister;
  final int pane;

  @override
  State<NetworkView> createState() => _NetworkViewState();
}

class _NetworkViewState extends State<NetworkView> {
  final net = NetworkService.instance;
  final _scroll = ScrollController();

  NightTheme get th => widget.app.theme;

  @override
  void initState() {
    super.initState();
    if (net.last == null && !net.scanning) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    await net.scan();
    if (mounted) await widget.lister.refresh();
  }

  static String serviceLabel(NetService s) => switch (s) {
    NetService.smb => 'SMB',
    NetService.afp => 'AFP',
    NetService.nfs => 'NFS',
    NetService.sftp => 'SSH/SFTP',
    NetService.ftp => 'FTP',
    NetService.http => 'HTTP',
    NetService.https => 'HTTPS',
    NetService.webdav => 'WebDAV',
    NetService.rdp => 'RDP',
    NetService.printer => t('printer'),
    NetService.dsm => 'NAS-Web',
  };

  String kindLabel(NetHost h) => switch (h.kind) {
    HostKind.nas => t('kindNas'),
    HostKind.domainController => t('kindDc'),
    HostKind.windows => t('kindWindows'),
    HostKind.mac => 'Mac',
    HostKind.linux => t('kindLinux'),
    HostKind.printer => t('printer'),
    HostKind.router => t('kindRouter'),
    HostKind.media => t('kindMedia'),
    HostKind.unknown => t('kindDevice'),
  };

  Future<void> _openHost(NetHost h) async {
    widget.app.setSource(widget.pane);
    if (h.services.contains(NetService.smb) ||
        h.services.contains(NetService.nfs)) {
      await widget.lister.open('smb://${h.address}');
    } else if (h.services.contains(NetService.sftp)) {
      await widget.lister.open('sftp://${h.address}/');
    } else if (h.services.contains(NetService.ftp)) {
      await widget.lister.open('ftp://${h.address}/');
    } else if (h.services.contains(NetService.webdav)) {
      await widget.lister.open('davs://${h.address}/');
    } else if (h.services.contains(NetService.https) ||
        h.services.contains(NetService.http) ||
        h.services.contains(NetService.dsm)) {
      await _web(h);
      return;
    } else {
      widget.app.say(t('noFileService', {'name': h.name}));
      return;
    }
    if (widget.lister.error != null) {
      widget.app.say(t('noAccess', {'e': widget.lister.error}));
    }
  }

  Future<void> _web(NetHost h) async {
    final port = h.ports.contains(5001)
        ? ':5001'
        : h.ports.contains(5000)
        ? ':5000'
        : '';
    final scheme = h.ports.contains(443) || port == ':5001' ? 'https' : 'http';
    await SystemService.openUrl('$scheme://${h.ip}$port/');
  }

  void _hostMenu(NetHost h, Offset pos) {
    showAdwMenu(context, th, pos, [
      if (h.services.contains(NetService.smb))
        MenuItemDef(
          t('openSmb'),
          Icons.folder_shared_rounded,
          () => widget.lister.open('smb://${h.address}'),
        ),
      if (h.services.contains(NetService.sftp))
        MenuItemDef(
          t('openSftp'),
          Icons.terminal_rounded,
          () => widget.lister.open('sftp://${h.address}/'),
        ),
      if (h.services.contains(NetService.ftp))
        MenuItemDef(
          t('openFtp'),
          Icons.cloud_download_rounded,
          () => widget.lister.open('ftp://${h.address}/'),
        ),
      if (h.services.any(
        (s) =>
            s == NetService.http ||
            s == NetService.https ||
            s == NetService.dsm,
      ))
        MenuItemDef(t('openWeb'), Icons.language_rounded, () => _web(h)),
      MenuItemDef(
        t('connectAs'),
        Icons.key_rounded,
        () => showConnectDialog(
          context,
          widget.app,
          initial: 'smb://${h.address}/',
          open: _openUrl,
        ),
      ),
      const MenuItemDef.divider(),
      MenuItemDef(
        t('copyAddress'),
        Icons.link_rounded,
        () => Clipboard.setData(ClipboardData(text: h.ip)),
      ),
      MenuItemDef(t('saveServer'), Icons.bookmark_add_rounded, () {
        final url = 'smb://${h.address}';
        widget.app.updateConfig(
          (c) => c.servers = [...c.servers.where((s) => s != url), url],
        );
      }),
    ]);
  }

  Future<void> _openUrl(String url) async {
    widget.app.setSource(widget.pane);
    await widget.lister.open(url);
    if (widget.lister.error != null) {
      widget.app.say(t('noAccess', {'e': widget.lister.error}));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: net,
      builder: (context, _) {
        final r = net.last;
        final groups = r?.grouped(t) ?? {};
        final mobile = Platform.isAndroid || Platform.isIOS;
        return ColoredBox(
          color: th.listBg,
          child: Scrollbar(
            controller: _scroll,
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              children: [
                Row(
                  children: [
                    NightIcon(Icons.lan_rounded, size: 30, color: th.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('network'),
                            style: nightText(
                              th,
                              size: 22,
                              weight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            net.scanning
                                ? t('scanStatus_${net.status}')
                                : r == null
                                ? t('scanHint')
                                : t('scanSummary', {
                                    'n': r.hosts.length,
                                    'time': Fs.fmtDate(r.time).split(' ').last,
                                  }),
                            style: nightText(
                              th,
                              size: 13,
                              color: th.listFg.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _pill(
                      Icons.dns_rounded,
                      t('connectServer'),
                      () => showConnectDialog(
                        context,
                        widget.app,
                        open: _openUrl,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _pill(
                      Icons.radar_rounded,
                      net.scanning ? t('scanning') : t('scanNetwork'),
                      net.scanning ? null : _scan,
                      primary: true,
                    ),
                  ],
                ),
                if (net.scanning) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: th.round(4),
                    child: LinearProgressIndicator(
                      value: net.progress,
                      minHeight: 5,
                      color: th.accent,
                      backgroundColor: th.buttonBg,
                    ),
                  ),
                ],
                if (mobile) ...[
                  const SizedBox(height: 12),
                  _note(Icons.info_outline_rounded, t('mobileNetworkNote')),
                ],
                if (r?.domain != null) ...[
                  const SizedBox(height: 16),
                  _domainCard(r!),
                ],
                if (widget.app.config.servers.isNotEmpty) ...[
                  _section(t('savedServers'), widget.app.config.servers.length),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final s in widget.app.config.servers)
                        _card(
                          icon: Icons.bookmark_rounded,
                          color: th.accent,
                          title: Uri.tryParse(s)?.host ?? s,
                          subtitle: s,
                          chips: [Uri.tryParse(s)?.scheme.toUpperCase() ?? ''],
                          onTap: () => _openUrl(s),
                          onMenu: (pos) => showAdwMenu(context, th, pos, [
                            MenuItemDef(
                              t('open'),
                              Icons.open_in_new_rounded,
                              () => _openUrl(s),
                            ),
                            MenuItemDef(
                              t('remove'),
                              Icons.delete_rounded,
                              () => widget.app.updateConfig(
                                (c) => c.servers = c.servers
                                    .where((x) => x != s)
                                    .toList(),
                              ),
                              danger: true,
                            ),
                          ]),
                        ),
                    ],
                  ),
                ],
                if (groups.isNotEmpty) const SizedBox(height: 8),
                Wrap(
                  spacing: 18,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  children: [
                    for (final g in groups.entries)
                      SizedBox(
                        width: 316,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _section(g.key, g.value.length),
                            for (final h in g.value)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Builder(
                                  builder: (context) {
                                    final (icon, color) = fileIcon(
                                      Entry(
                                        '',
                                        true,
                                        0,
                                        DateTime(0),
                                        kind: 'host:${h.kind.name}',
                                      ),
                                      th,
                                    );
                                    return _card(
                                      icon: icon,
                                      color: color,
                                      title: h.name,
                                      subtitle: [
                                        h.ip,
                                        if (h.model != null) h.model!,
                                        kindLabel(h),
                                        if (h.isMasterBrowser)
                                          t('masterBrowser'),
                                      ].join(' · '),
                                      chips: [
                                        for (final s in h.services)
                                          serviceLabel(s),
                                      ],
                                      onTap: () => _openHost(h),
                                      onMenu: (pos) => _hostMenu(h, pos),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (r != null && r.hosts.isEmpty && !net.scanning) ...[
                  const SizedBox(height: 40),
                  Center(
                    child: NightIcon(
                      Icons.wifi_find_rounded,
                      size: 80,
                      color: th.listFg.withValues(alpha: 0.2),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      t('noHosts'),
                      style: nightText(
                        th,
                        size: 15,
                        color: th.listFg.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pill(
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool primary = false,
  }) => Material(
    color: primary ? th.accent : th.buttonBg,
    borderRadius: th.round(20),
    child: InkWell(
      borderRadius: th.round(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NightIcon(
              icon,
              size: 17,
              color: primary ? Colors.white : th.listFg,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: nightText(
                th,
                size: 13,
                weight: FontWeight.w600,
                color: primary ? Colors.white : th.listFg,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _section(String title, int n) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
    child: Row(
      children: [
        Text(
          title,
          style: nightText(
            th,
            size: 14,
            weight: FontWeight.w700,
            color: th.listFg.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(width: 8),
        Chip2('$n', theme: th, color: th.listFg.withValues(alpha: 0.6)),
      ],
    ),
  );

  Widget _note(IconData icon, String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: th.accent.withValues(alpha: 0.08),
      borderRadius: th.round(10),
    ),
    child: Row(
      children: [
        NightIcon(icon, color: th.accent, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: nightText(th, size: 13))),
      ],
    ),
  );

  Widget _domainCard(ScanResult r) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          const Color(0xff9141ac).withValues(alpha: 0.16),
          th.accent.withValues(alpha: 0.10),
        ],
      ),
      borderRadius: th.round(12),
      border: Border.all(color: const Color(0xff9141ac).withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        const NightIcon(
          Icons.domain_rounded,
          size: 34,
          color: Color(0xff9141ac),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('domainFound', {'name': r.domain!.toUpperCase()}),
                style: nightText(th, size: 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                () {
                  final dcs = {
                    ...r.domainControllers,
                    for (final h in r.hosts)
                      if (h.isDc) '${h.name} (${h.ip})',
                  };
                  return dcs.isEmpty
                      ? t('domainNoDc')
                      : t('domainDcs', {'list': dcs.join(', ')});
                }(),
                style: nightText(
                  th,
                  size: 12.5,
                  color: th.listFg.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _card({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required List<String> chips,
    required VoidCallback onTap,
    required void Function(Offset) onMenu,
  }) {
    return SizedBox(
      width: 300,
      child: Material(
        color: th.edgy
            ? th.panel
            : th.dark
            ? const Color(0xff2a2a2e)
            : const Color(0xfff6f6f8),
        borderRadius: th.round(12),
        child: InkWell(
          borderRadius: th.round(12),
          onTap: onTap,
          onSecondaryTapUp: (d) => onMenu(d.globalPosition),
          onLongPress: () {},
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: th.round(12),
              border: Border.all(color: th.light),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: th.round(10),
                  ),
                  child: NightIcon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: nightText(th, size: 14, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: nightText(
                          th,
                          size: 12,
                          color: th.listFg.withValues(alpha: 0.6),
                        ),
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            for (final c in chips)
                              Chip2(c, theme: th, color: color),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
