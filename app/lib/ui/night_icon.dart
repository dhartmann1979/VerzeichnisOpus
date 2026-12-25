/// Symbole: im Tafkardarso-Design das eigene kantige Set, sonst Material.
library;

import 'package:material_ui/material_ui.dart';

import 'icon_set.dart';

/// Merker im Flutter-Theme, ob das kantige Design aktiv ist.
class EdgyStyle extends ThemeExtension<EdgyStyle> {
  const EdgyStyle(this.on);
  final bool on;

  @override
  EdgyStyle copyWith({bool? on}) => EdgyStyle(on ?? this.on);

  @override
  EdgyStyle lerp(EdgyStyle? other, double t) => t < 0.5 ? this : other ?? this;
}

/// Ersatz für [Icon]. Fehlt ein Symbol im Set, erscheint das von Material.
class NightIcon extends StatelessWidget {
  const NightIcon(this.icon, {super.key, this.size, this.color});
  final IconData? icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final edgy = Theme.of(context).extension<EdgyStyle>()?.on ?? false;
    final name = edgy ? edgyNames[icon] : null;
    if (name == null) return Icon(icon, size: size, color: color);
    final it = IconTheme.of(context);
    final s = size ?? it.size ?? 24;
    // Center wie bei [Icon]: feste Vorgaben von außen strecken nichts
    return SizedBox.square(
      dimension: s,
      child: Center(
        child: CustomPaint(
          size: Size.square(s),
          painter: _EdgyPainter(name, color ?? it.color ?? Colors.white),
        ),
      ),
    );
  }
}

class _EdgyPainter extends CustomPainter {
  _EdgyPainter(this.name, this.color);
  final String name;
  final Color color;

  static final _cache = <String, (Path, Path)>{};

  @override
  void paint(Canvas canvas, Size size) {
    final (lines, area) = _cache.putIfAbsent(name, () {
      final (l, a, _) = iconSet[name]!;
      return (parseIconPath(l), parseIconPath(a));
    });
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      area,
      Paint()..color = color.withValues(alpha: color.a * 0.3),
    );
    canvas.drawPath(
      lines,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        // Kleine Symbole etwas kräftiger, damit sie lesbar bleiben
        ..strokeWidth = size.width < 20 ? 2 : 1.8
        ..strokeMiterLimit = 10,
    );
  }

  @override
  bool shouldRepaint(_EdgyPainter old) =>
      old.name != name || old.color != color;
}

/// Liest die Pfade des Icon-Sets. Es kommen nur gerade Linien vor
/// (M, L, H, V, Z, groß = absolut, klein = relativ).
Path parseIconPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MLHVZmlhvz]|-?(?:\d+\.?\d*|\.\d+)')
      .allMatches(d)
      .map((m) => m[0]!)
      .toList();
  var i = 0, cmd = '';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        final a = next(), b = next();
        sx = x = rel ? x + a : a;
        sy = y = rel ? y + b : b;
        path.moveTo(x, y);
        cmd = rel ? 'l' : 'L'; // weitere Paare sind Linien
      case 'L':
        final a = next(), b = next();
        x = rel ? x + a : a;
        y = rel ? y + b : b;
        path.lineTo(x, y);
      case 'H':
        final a = next();
        x = rel ? x + a : a;
        path.lineTo(x, y);
      case 'V':
        final b = next();
        y = rel ? y + b : b;
        path.lineTo(x, y);
      case 'Z':
        path.close();
        x = sx;
        y = sy;
      default:
        throw FormatException('Unbekannter Pfadbefehl', d);
    }
  }
  return path;
}

/// Welches Symbol des Sets zu welchem Material-Symbol gehört.
final edgyNames = <IconData, String>{
  Icons.add: 'plus',
  Icons.add_rounded: 'plus',
  Icons.add_circle_outline_rounded: 'plus',
  Icons.add_link_rounded: 'link',
  Icons.link_rounded: 'link',
  Icons.add_to_drive_rounded: 'cloud',
  Icons.cloud_rounded: 'cloud',
  Icons.cloud_download_rounded: 'cloud',
  Icons.cloud_sync_rounded: 'sync',
  Icons.admin_panel_settings_rounded: 'shield',
  Icons.album_rounded: 'disc',
  Icons.apps_rounded: 'app',
  Icons.archive_outlined: 'archive',
  Icons.inventory_2_rounded: 'archive',
  Icons.arrow_back: 'back',
  Icons.arrow_back_rounded: 'back',
  Icons.chevron_left: 'back',
  Icons.arrow_forward: 'forward',
  Icons.arrow_forward_rounded: 'forward',
  Icons.arrow_upward: 'up',
  Icons.arrow_upward_rounded: 'up',
  Icons.arrow_downward_rounded: 'down',
  Icons.article_rounded: 'text',
  Icons.description_rounded: 'text',
  Icons.description_outlined: 'text',
  Icons.auto_awesome: 'star',
  Icons.bookmark: 'bookmark',
  Icons.bookmark_rounded: 'bookmark',
  Icons.bookmark_add_rounded: 'bookmark-add',
  Icons.bookmark_remove_rounded: 'bookmark-remove',
  Icons.cancel: 'close',
  Icons.close: 'close',
  Icons.close_rounded: 'close',
  Icons.check_rounded: 'check',
  Icons.chevron_right: 'chevron-right',
  Icons.chevron_right_rounded: 'chevron-right',
  Icons.code: 'code',
  Icons.code_rounded: 'code',
  Icons.computer_rounded: 'display',
  Icons.desktop_windows_rounded: 'display',
  Icons.content_copy_rounded: 'copy',
  Icons.copy: 'copy',
  Icons.copy_all_rounded: 'copy',
  Icons.content_cut_rounded: 'cut',
  Icons.content_paste_rounded: 'paste',
  Icons.content_paste_go_rounded: 'paste',
  Icons.create_new_folder_rounded: 'folder-new',
  Icons.crop_square_rounded: 'maximize',
  Icons.delete: 'trash',
  Icons.delete_rounded: 'trash',
  Icons.delete_forever_rounded: 'trash',
  Icons.delete_outline: 'trash',
  Icons.delete_sweep_rounded: 'trash',
  Icons.devices_other_rounded: 'laptop',
  Icons.laptop_mac_rounded: 'laptop',
  Icons.dns_rounded: 'server',
  Icons.domain_rounded: 'domain',
  Icons.download: 'download',
  Icons.download_rounded: 'download',
  Icons.system_update_alt_rounded: 'download',
  Icons.drive_file_rename_outline_rounded: 'pen',
  Icons.edit: 'pen',
  Icons.eject_rounded: 'eject',
  Icons.folder: 'folder',
  Icons.folder_rounded: 'folder',
  Icons.folder_open_rounded: 'folder-open',
  Icons.folder_shared_rounded: 'folder-shared',
  Icons.folder_special: 'folder-link',
  Icons.folder_special_rounded: 'folder-link',
  Icons.folder_zip_rounded: 'zip',
  Icons.font_download_rounded: 'font',
  Icons.grid_view: 'grid',
  Icons.grid_view_rounded: 'grid',
  Icons.home_rounded: 'home',
  Icons.image_rounded: 'image',
  Icons.image_outlined: 'image',
  Icons.info_outline: 'info',
  Icons.info_outline_rounded: 'info',
  Icons.info_rounded: 'info',
  Icons.insert_drive_file_rounded: 'file',
  Icons.insert_drive_file_outlined: 'file',
  Icons.note_add_rounded: 'file',
  Icons.key_rounded: 'key',
  Icons.keyboard_rounded: 'keyboard',
  Icons.lan_rounded: 'network',
  Icons.lock_person_rounded: 'lock',
  Icons.logout_rounded: 'logout',
  Icons.manage_accounts_rounded: 'user',
  Icons.person_rounded: 'user',
  Icons.arrow_drop_down_rounded: 'chevron-down',
  Icons.menu_rounded: 'menu',
  Icons.minimize_rounded: 'minus',
  Icons.more_vert_rounded: 'more',
  Icons.movie_rounded: 'film',
  Icons.movie_outlined: 'film',
  Icons.music_note_rounded: 'music',
  Icons.music_note_outlined: 'music',
  Icons.open_in_new_rounded: 'open-new',
  Icons.phone_iphone_rounded: 'phone',
  Icons.smartphone_rounded: 'phone',
  Icons.photo_camera_rounded: 'camera',
  Icons.picture_as_pdf_rounded: 'pdf',
  Icons.print_rounded: 'printer',
  Icons.radar_rounded: 'scan',
  Icons.wifi_find_rounded: 'scan',
  Icons.refresh: 'refresh',
  Icons.refresh_rounded: 'refresh',
  Icons.router_rounded: 'router',
  Icons.schedule_rounded: 'clock',
  Icons.search_rounded: 'search',
  Icons.select_all_rounded: 'select-all',
  Icons.settings: 'gear',
  Icons.settings_rounded: 'gear',
  Icons.slideshow_rounded: 'slides',
  Icons.smart_button_rounded: 'buttons',
  Icons.sort_rounded: 'sort',
  Icons.storage: 'drive',
  Icons.storage_rounded: 'drive',
  Icons.tab_rounded: 'tab',
  Icons.table_chart_rounded: 'table',
  Icons.terminal_rounded: 'terminal',
  Icons.tune_rounded: 'sliders',
  Icons.tv_rounded: 'tv',
  Icons.unarchive_rounded: 'unzip',
  Icons.usb_rounded: 'usb',
  Icons.vertical_split_rounded: 'split',
  Icons.view_column: 'split',
  Icons.view_column_rounded: 'split',
  Icons.view_list_rounded: 'list',
  Icons.view_sidebar_rounded: 'sidebar',
  Icons.visibility: 'eye',
  Icons.visibility_rounded: 'eye',
  Icons.visibility_off: 'eye-off',
  Icons.visibility_off_rounded: 'eye-off',
};
