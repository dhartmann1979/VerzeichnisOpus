/// Bausteine des modernen Layouts (GNOME/libadwaita-Stil).
library;

import 'package:material_ui/material_ui.dart';

import '../../models/themes.dart';
import '../../services/fs.dart';
import '../../services/system.dart';
import '../effects.dart';
import '../night_icon.dart';

/// Symbol und Farbe je Dateityp.
(IconData, Color) fileIcon(Entry e, NightTheme th) {
  final (icon, color) = _fileIcon(e, th);
  // Auf dem fast schwarzen Grund brauchen die Farben mehr Licht
  return th.edgy && color != th.dirFg
      ? (icon, Color.lerp(color, Colors.white, 0.3)!)
      : (icon, color);
}

(IconData, Color) _fileIcon(Entry e, NightTheme th) {
  final k = e.kind;
  if (k != null) {
    if (k.startsWith('host:')) {
      return switch (k.substring(5)) {
        'nas' => (Icons.dns_rounded, const Color(0xff2190a4)),
        'domainController' => (
          Icons.admin_panel_settings_rounded,
          const Color(0xff9141ac),
        ),
        'windows' => (Icons.desktop_windows_rounded, const Color(0xff3584e4)),
        'mac' => (Icons.laptop_mac_rounded, const Color(0xff77767b)),
        'linux' => (Icons.terminal_rounded, const Color(0xffe66100)),
        'printer' => (Icons.print_rounded, const Color(0xff6f8396)),
        'router' => (Icons.router_rounded, const Color(0xff3a944a)),
        'media' => (Icons.tv_rounded, const Color(0xffd56199)),
        _ => (Icons.devices_other_rounded, const Color(0xff77767b)),
      };
    }
    if (k == 'share') return (Icons.folder_shared_rounded, th.dirFg);
  }
  if (e.isDir) {
    return (
      e.isLink ? Icons.folder_special_rounded : Icons.folder_rounded,
      th.dirFg,
    );
  }
  if (Fs.imageExts.contains(e.ext) ||
      const {
        '.svg',
        '.tif',
        '.tiff',
        '.heic',
        '.raw',
        '.iff',
        '.ilbm',
      }.contains(e.ext)) {
    return (Icons.image_rounded, const Color(0xff26a269));
  }
  switch (e.ext) {
    case '.zip' ||
        '.lha' ||
        '.lzh' ||
        '.7z' ||
        '.rar' ||
        '.gz' ||
        '.xz' ||
        '.tar' ||
        '.bz2' ||
        '.zst' ||
        '.tgz' ||
        '.adf' ||
        '.dms':
      return (Icons.inventory_2_rounded, const Color(0xffc64600));
    case '.mp3' ||
        '.wav' ||
        '.ogg' ||
        '.flac' ||
        '.m4a' ||
        '.aac' ||
        '.opus' ||
        '.mod' ||
        '.8svx':
      return (Icons.music_note_rounded, const Color(0xffc061cb));
    case '.mp4' || '.mkv' || '.avi' || '.mov' || '.webm' || '.wmv' || '.m4v':
      return (Icons.movie_rounded, const Color(0xffe01b24));
    case '.pdf':
      return (Icons.picture_as_pdf_rounded, const Color(0xffe01b24));
    case '.doc' || '.docx' || '.odt' || '.rtf':
      return (Icons.article_rounded, const Color(0xff1c71d8));
    case '.xls' || '.xlsx' || '.ods' || '.csv':
      return (Icons.table_chart_rounded, const Color(0xff2ec27e));
    case '.ppt' || '.pptx' || '.odp':
      return (Icons.slideshow_rounded, const Color(0xffe66100));
    case '.txt' || '.md' || '.readme' || '.guide' || '.log' || '.nfo':
      return (Icons.description_rounded, const Color(0xff77767b));
    case '.dart' ||
        '.c' ||
        '.h' ||
        '.cpp' ||
        '.py' ||
        '.js' ||
        '.ts' ||
        '.json' ||
        '.yaml' ||
        '.yml' ||
        '.sh' ||
        '.rexx' ||
        '.html' ||
        '.css' ||
        '.xml' ||
        '.rs' ||
        '.go' ||
        '.java' ||
        '.kt':
      return (Icons.code_rounded, const Color(0xff9141ac));
    case '.exe' ||
        '.msi' ||
        '.appimage' ||
        '.deb' ||
        '.rpm' ||
        '.apk' ||
        '.dmg' ||
        '.pkg':
      return (Icons.apps_rounded, const Color(0xff3584e4));
    case '.iso' || '.img':
      return (Icons.album_rounded, const Color(0xff5e5c64));
    case '.ttf' || '.otf' || '.woff' || '.woff2':
      return (Icons.font_download_rounded, const Color(0xff865e3c));
  }
  return (Icons.insert_drive_file_rounded, th.listFg.withValues(alpha: 0.55));
}

/// Flacher, runder Symbolknopf wie in einer GNOME-Headerbar.
class AdwIconButton extends StatefulWidget {
  const AdwIconButton({
    super.key,
    required this.theme,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.active = false,
    this.size = 34,
    this.iconSize = 18,
    this.color,
    this.filled = false,
  });

  final NightTheme theme;
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool active;
  final double size;
  final double iconSize;
  final Color? color;
  final bool filled;

  @override
  State<AdwIconButton> createState() => _AdwIconButtonState();
}

class _AdwIconButtonState extends State<AdwIconButton> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    final enabled = widget.onTap != null;
    var bg = widget.filled ? th.buttonBg : Colors.transparent;
    if (widget.active) bg = th.listFg.withValues(alpha: 0.12);
    if (enabled && _hover) {
      bg = Color.alphaBlend(
        th.listFg.withValues(alpha: _down ? 0.16 : 0.08),
        bg,
      );
    }
    final fg = (widget.color ?? th.listFg).withValues(
      alpha: enabled ? 0.9 : 0.3,
    );
    Widget w = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = _down = false),
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(color: bg, borderRadius: th.round(8)),
          child: NightIcon(widget.icon, size: widget.iconSize, color: fg),
        ),
      ),
    );
    if (widget.tooltip != null) {
      w = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 500),
        child: w,
      );
    }
    return w;
  }
}

/// Zusammenhängende Knopfgruppe (z. B. Liste/Kacheln).
class AdwToggleGroup extends StatelessWidget {
  const AdwToggleGroup({
    super.key,
    required this.theme,
    required this.items,
    required this.selected,
    required this.onSelect,
  });
  final NightTheme theme;
  final List<(IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: theme.buttonBg,
      borderRadius: theme.round(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++)
          AdwIconButton(
            theme: theme,
            icon: items[i].$1,
            tooltip: items[i].$2,
            size: 30,
            iconSize: 17,
            active: i == selected,
            onTap: () => onSelect(i),
          ),
      ],
    ),
  );
}

/// Belegungsbalken eines Laufwerks.
class UsageBar extends StatelessWidget {
  const UsageBar({
    super.key,
    required this.theme,
    required this.value,
    this.height = 4,
  });
  final NightTheme theme;
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = value > 0.9
        ? theme.danger
        : value > 0.75
        ? const Color(0xffe5a50a)
        : theme.accent;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: theme.listFg.withValues(alpha: 0.1)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1),
              child: ColoredBox(color: c),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kleines farbiges Etikett („SMB“, „NFS“ …).
class Chip2 extends StatelessWidget {
  const Chip2(this.label, {super.key, required this.theme, this.color});
  final String label;
  final NightTheme theme;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? theme.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: theme.round(20),
      ),
      child: Text(
        label,
        style: nightText(theme, size: 10.5, color: c, weight: FontWeight.w700),
      ),
    );
  }
}

/// Einfaches Popup-Menü im Adwaita-Stil.
class MenuItemDef {
  const MenuItemDef(
    this.label,
    this.icon,
    this.onTap, {
    this.shortcut,
    this.danger = false,
    this.enabled = true,
  });
  const MenuItemDef.divider()
    : label = '',
      icon = null,
      onTap = null,
      shortcut = null,
      danger = false,
      enabled = true;
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final String? shortcut;
  final bool danger;
  final bool enabled;
  bool get isDivider => label.isEmpty;
}

Future<void> showAdwMenu(
  BuildContext context,
  NightTheme th,
  Offset pos,
  List<MenuItemDef> items,
) async {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final picked = await showMenu<int>(
    context: context,
    color: th.popup,
    elevation: 10,
    shape: th.shape(12, side: BorderSide(color: th.light)),
    position: RelativeRect.fromRect(
      pos & const Size(1, 1),
      Offset.zero & overlay.size,
    ),
    menuPadding: const EdgeInsets.all(6),
    constraints: const BoxConstraints(minWidth: 290, maxWidth: 360),
    items: [
      for (var i = 0; i < items.length; i++)
        if (items[i].isDivider)
          const PopupMenuDivider(height: 9)
        else
          PopupMenuItem<int>(
            value: i,
            height: 34,
            enabled: items[i].enabled,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                NightIcon(
                  items[i].icon,
                  size: 17,
                  color: items[i].danger
                      ? th.danger
                      : th.listFg.withValues(
                          alpha: items[i].enabled ? 0.75 : 0.3,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[i].label,
                    style: nightText(
                      th,
                      size: 13.5,
                      color: items[i].danger
                          ? th.danger
                          : th.listFg.withValues(
                              alpha: items[i].enabled ? 1 : 0.4,
                            ),
                    ),
                  ),
                ),
                if (items[i].shortcut != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 18),
                    child: Text(
                      items[i].shortcut!,
                      style: nightText(
                        th,
                        size: 12,
                        color: th.listFg.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
              ],
            ),
          ),
    ],
  );
  if (picked != null) items[picked].onTap?.call();
}

/// Macht einen Bereich zur Titelleiste: ziehen verschiebt das Fenster,
/// Doppelklick maximiert (nur bei eigener Headerbar unter Linux).
Widget windowDrag(Widget child) {
  if (!SystemService.customTitleBar) return child;
  return GestureDetector(
    behavior: HitTestBehavior.translucent,
    onPanStart: (_) => SystemService.windowAction('startDrag'),
    onDoubleTap: () => SystemService.windowAction('toggleMaximize'),
    onSecondaryTapUp: (_) => SystemService.windowAction('showMenu'),
    child: child,
  );
}

/// Fensterknöpfe nach GNOME-Einstellung („appmenu:minimize,maximize,close“).
class WindowButtons extends StatelessWidget {
  const WindowButtons({
    super.key,
    required this.theme,
    this.layout,
    this.left = false,
  });
  final NightTheme theme;
  final String? layout;
  final bool left;

  @override
  Widget build(BuildContext context) {
    if (!SystemService.customTitleBar) return const SizedBox.shrink();
    final parts = (layout ?? 'appmenu:minimize,maximize,close').split(':');
    final side = left ? parts.first : (parts.length > 1 ? parts[1] : '');
    final which = side
        .split(',')
        .where((b) => const {'minimize', 'maximize', 'close'}.contains(b))
        .toList();
    if (which.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(left: left ? 0 : 6, right: left ? 6 : 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final b in which)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _WinButton(
                theme: theme,
                icon: switch (b) {
                  'minimize' => Icons.minimize_rounded,
                  'maximize' => Icons.crop_square_rounded,
                  _ => Icons.close_rounded,
                },
                onTap: () => SystemService.windowAction(
                  b == 'maximize' ? 'toggleMaximize' : b,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WinButton extends StatefulWidget {
  const _WinButton({
    required this.theme,
    required this.icon,
    required this.onTap,
  });
  final NightTheme theme;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_WinButton> createState() => _WinButtonState();
}

class _WinButtonState extends State<_WinButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final th = widget.theme;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: th.listFg.withValues(alpha: _hover ? 0.18 : 0.1),
          ),
          child: NightIcon(widget.icon, size: 14, color: th.listFg),
        ),
      ),
    );
  }
}
