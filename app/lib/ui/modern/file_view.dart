/// Dateiansicht des modernen Layouts: Liste mit Spalten oder Kacheln mit
/// Vorschaubildern, Mehrfachauswahl, Kontextmenü und Drag & Drop.
library;

import 'dart:io';

import 'package:flutter/gestures.dart' show kMiddleMouseButton;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../i18n.dart';
import '../../models/themes.dart';
import '../../services/thumbs.dart';
import '../../services/remote.dart';
import '../../services/fs.dart';
import '../../services/system.dart';
import '../../services/vfs.dart';
import '../../state/app_state.dart';
import '../../state/lister.dart';
import '../effects.dart';
import 'actions.dart';
import 'network_view.dart';
import 'widgets.dart';

bool get _touch => Platform.isAndroid || Platform.isIOS;

class FileView extends StatefulWidget {
  const FileView({
    super.key,
    required this.app,
    required this.lister,
    required this.pane,
    required this.actions,
  });

  final AppState app;
  final ListerState lister;
  final int pane;
  final FileActions actions;

  @override
  State<FileView> createState() => _FileViewState();
}

class _FileViewState extends State<FileView> {
  final _focus = FocusNode(debugLabel: 'files');
  int? _lastTapIndex;
  DateTime _lastTap = DateTime(0);
  int? _hover;
  bool _dropHover = false;
  String? _dropFolder;

  AppState get app => widget.app;
  ListerState get l => widget.lister;
  OpusTheme get th => app.theme;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _activatePane() {
    app.setSource(widget.pane);
    if (!_focus.hasFocus) _focus.requestFocus();
  }

  void _tap(int i, {bool secondary = false}) {
    _activatePane();
    final kb = HardwareKeyboard.instance;
    final ctrl = kb.isControlPressed || kb.isMetaPressed;
    final shift = kb.isShiftPressed;
    final e = l.entries[i];
    if (secondary) {
      if (!l.selected.contains(e.path)) l.toggle(i, exclusive: true);
      return;
    }
    if (_touch) {
      if (l.selected.isNotEmpty) {
        l.toggle(i);
      } else {
        widget.actions.open(context, l, e);
      }
      return;
    }
    if (shift) {
      l.toggle(i, range: true);
    } else if (ctrl) {
      l.toggle(i);
    } else {
      final now = DateTime.now();
      final dbl =
          _lastTapIndex == i &&
          now.difference(_lastTap) < const Duration(milliseconds: 420);
      _lastTap = now;
      _lastTapIndex = i;
      l.toggle(i, exclusive: true);
      if (dbl || app.config.singleClick) {
        _lastTapIndex = null;
        widget.actions.open(context, l, e);
      }
    }
  }

  // ---------------------------------------------------------- Tastatur

  KeyEventResult _onKey(FocusNode node, KeyEvent ev) {
    if (ev is! KeyDownEvent && ev is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final n = l.entries.length;
    final k = ev.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    int? cur = l.lastClicked;
    int step(int d) => ((cur ?? (d > 0 ? -1 : n)) + d).clamp(0, n - 1);
    final cols = l.grid ? _gridColumns : 1;
    int? next;
    if (k == LogicalKeyboardKey.arrowDown) next = step(cols);
    if (k == LogicalKeyboardKey.arrowUp) next = step(-cols);
    if (l.grid && k == LogicalKeyboardKey.arrowRight) next = step(1);
    if (l.grid && k == LogicalKeyboardKey.arrowLeft) next = step(-1);
    if (k == LogicalKeyboardKey.home) next = 0;
    if (k == LogicalKeyboardKey.end) next = n - 1;
    if (k == LogicalKeyboardKey.pageDown) next = step(12 * cols);
    if (k == LogicalKeyboardKey.pageUp) next = step(-12 * cols);
    if (next != null && n > 0) {
      l.toggle(next, range: shift, exclusive: !shift);
      _ensureVisible(next);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      final sel = l.selection;
      if (sel.length == 1) widget.actions.open(context, l, sel.first);
      return KeyEventResult.handled;
    }
    // Tippen springt zum ersten passenden Namen
    final ch = ev.character;
    if (ch != null &&
        ch.length == 1 &&
        RegExp(r'[\w.\-]').hasMatch(ch) &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isAltPressed) {
      _typeAhead += ch.toLowerCase();
      _typeTime = DateTime.now();
      final i = l.entries.indexWhere(
        (e) => e.name.toLowerCase().startsWith(_typeAhead),
      );
      if (i >= 0) {
        l.toggle(i, exclusive: true);
        _ensureVisible(i);
      }
      Future.delayed(const Duration(milliseconds: 900), () {
        if (DateTime.now().difference(_typeTime).inMilliseconds >= 850) {
          _typeAhead = '';
        }
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String _typeAhead = '';
  DateTime _typeTime = DateTime(0);
  int _gridColumns = 1;

  double get _rowH => _touch ? 52 : 34;

  void _ensureVisible(int i) {
    if (!l.scroll.hasClients) return;
    final pos = l.scroll.position;
    double top, h;
    if (l.grid) {
      final tile = _tileExtent;
      top = (i ~/ _gridColumns) * tile;
      h = tile;
    } else {
      top = i * _rowH;
      h = _rowH;
    }
    if (top < pos.pixels) {
      l.scroll.jumpTo(top);
    } else if (top + h > pos.pixels + pos.viewportDimension) {
      l.scroll.jumpTo(
        (top + h - pos.viewportDimension).clamp(0, pos.maxScrollExtent),
      );
    }
  }

  double get _tileExtent => app.config.iconSize + 62;

  // ------------------------------------------------------- Kontextmenü

  Future<void> _contextMenu(Offset pos, Entry? e) async {
    _activatePane();
    final a = widget.actions;
    final sel = l.selection;
    final cloud = RemoteFs.isRemote(l.path);
    final virtualRoot =
        Vfs.isNetwork(l.path) ||
        Vfs.isRecent(l.path) ||
        Vfs.isRemoteUrl(l.path);
    final hasClip = app.clipboard?.paths.isNotEmpty ?? false;
    final items = <MenuItemDef>[];
    if (e != null) {
      final single = sel.length <= 1;
      items.addAll([
        MenuItemDef(
          t('open'),
          Icons.open_in_new_rounded,
          () => a.open(context, l, e),
        ),
        if (e.isDir)
          MenuItemDef(
            t('openNewTab'),
            Icons.tab_rounded,
            () => a.open(context, l, e, newTab: true),
            shortcut: t('middleClick'),
          ),
        if (e.isDir && app.config.dualPane)
          MenuItemDef(
            t('openOtherPane'),
            Icons.vertical_split_rounded,
            () => app.panes[1 - widget.pane].current.open(e.path),
          ),
        if (!e.isDir && !cloud && SystemService.isDesktop)
          MenuItemDef(
            t('openWith'),
            Icons.apps_rounded,
            () => SystemService.openWith(e.path),
          ),
        const MenuItemDef.divider(),
        if (!virtualRoot) ...[
          MenuItemDef(
            t('cut'),
            Icons.content_cut_rounded,
            () => a.copy(cut: true),
            shortcut: 'Strg+X',
          ),
          MenuItemDef(
            t('copy'),
            Icons.content_copy_rounded,
            () => a.copy(),
            shortcut: 'Strg+C',
          ),
          if (hasClip && e.isDir)
            MenuItemDef(
              t('pasteInto'),
              Icons.content_paste_go_rounded,
              () async {
                await a.transfer(
                  context,
                  app.clipboard!.paths,
                  e.path,
                  move: app.clipboard!.cut,
                );
              },
            ),
          MenuItemDef(
            single ? t('rename') : t('batchRenameMenu'),
            Icons.drive_file_rename_outline_rounded,
            () => a.rename(context),
            shortcut: 'F2',
          ),
          if (!cloud)
            MenuItemDef(
              t('duplicate'),
              Icons.copy_all_rounded,
              () => a.transfer(
                context,
                sel.map((x) => x.path).toList(),
                l.path,
                move: false,
              ),
            ),
          const MenuItemDef.divider(),
          if (!cloud && !l.isVirtual)
            MenuItemDef(
              t('compress'),
              Icons.folder_zip_rounded,
              () => a.compress(context),
            ),
          if (!cloud && FileActions.canExtract(e))
            MenuItemDef(
              t('extractHere'),
              Icons.unarchive_rounded,
              () => a.extract(context),
            ),
          if (e.isDir)
            MenuItemDef(
              t('bookmarkThis'),
              Icons.bookmark_add_rounded,
              () => a.bookmark(e.path),
            ),
          MenuItemDef(t('copyPath'), Icons.link_rounded, a.copyPath),
          if (e.isDir && SystemService.isDesktop && !cloud)
            MenuItemDef(
              t('openTerminal'),
              Icons.terminal_rounded,
              () => SystemService.terminal(e.path),
            ),
          const MenuItemDef.divider(),
          if (SystemService.hasTrash && !cloud)
            MenuItemDef(
              t('moveToTrash'),
              Icons.delete_rounded,
              () => a.trash(context),
              shortcut: 'Entf',
              danger: true,
            ),
          MenuItemDef(
            t('deletePermanent'),
            Icons.delete_forever_rounded,
            () => a.trash(context, permanent: true),
            shortcut: 'Umschalt+Entf',
            danger: true,
          ),
          const MenuItemDef.divider(),
        ],
        MenuItemDef(
          t('properties'),
          Icons.info_outline_rounded,
          () => a.properties(context),
          shortcut: 'Strg+I',
        ),
      ]);
    } else {
      if (virtualRoot) {
        items.add(
          MenuItemDef(
            t('refresh'),
            Icons.refresh_rounded,
            () => l.refresh(),
            shortcut: 'F5',
          ),
        );
      } else {
        items.addAll([
          MenuItemDef(
            t('newFolder'),
            Icons.create_new_folder_rounded,
            () => a.newFolder(context),
            shortcut: 'Strg+Umschalt+N',
          ),
          if (!cloud)
            MenuItemDef(t('newFile'), Icons.note_add_rounded, () {
              app.setSource(widget.pane);
              widget.actions.exec.run(context, 'newfile');
            }),
          if (!cloud && !RemoteFs.isRemote(l.path))
            for (final tpl in SystemService.templates)
              MenuItemDef(
                t('newDoc', {'n': p.basenameWithoutExtension(tpl)}),
                Icons.description_outlined,
                () => a.newFromTemplate(tpl),
              ),
          MenuItemDef(
            t('paste'),
            Icons.content_paste_rounded,
            hasClip ? () => a.paste(context, l) : null,
            shortcut: 'Strg+V',
            enabled: hasClip,
          ),
          const MenuItemDef.divider(),
          MenuItemDef(
            t('selectAll'),
            Icons.select_all_rounded,
            l.selectAll,
            shortcut: 'Strg+A',
          ),
          MenuItemDef(
            l.grid ? t('viewList') : t('viewGrid'),
            l.grid ? Icons.view_list_rounded : Icons.grid_view_rounded,
            () {
              l.grid = !l.grid;
              l.reapply();
            },
          ),
          MenuItemDef(
            app.config.showHidden ? t('hideHidden') : t('showHidden'),
            Icons.visibility_rounded,
            () => app.updateConfig((c) => c.showHidden = !c.showHidden),
            shortcut: 'Strg+H',
          ),
          const MenuItemDef.divider(),
          if (!cloud && SystemService.isDesktop)
            MenuItemDef(
              t('openTerminal'),
              Icons.terminal_rounded,
              () => SystemService.terminal(l.path),
            ),
          MenuItemDef(
            t('bookmarkThis'),
            Icons.bookmark_add_rounded,
            () => a.bookmark(),
          ),
          MenuItemDef(t('properties'), Icons.info_outline_rounded, () {
            l.selectNone();
            a.properties(context);
          }),
        ]);
      }
    }
    if (!mounted) return;
    await showAdwMenu(context, th, pos, items);
  }

  // ---------------------------------------------------------------- Bau

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: l,
      builder: (context, _) {
        if (Vfs.isNetwork(l.path)) {
          return NetworkView(app: app, lister: l, pane: widget.pane);
        }
        Widget body;
        if (l.error != null) {
          body = _placeholder(
            Icons.block_rounded,
            t('noAccessTitle'),
            '${l.error}',
          );
        } else if (l.entries.isEmpty && !l.loading && !l.searching) {
          body = l.isSearch
              ? _placeholder(
                  Icons.search_off_rounded,
                  t('noResults'),
                  t('noResultsHint', {'q': l.searchQuery}),
                )
              : _placeholder(
                  Icons.folder_open_rounded,
                  t('emptyFolder'),
                  t('emptyFolderHint'),
                );
        } else {
          body = l.grid ? _grid() : _list();
        }
        final view = Focus(
          focusNode: _focus,
          onKeyEvent: _onKey,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _activatePane();
              if (!_touch) l.selectNone();
            },
            onSecondaryTapUp: (d) => _contextMenu(d.globalPosition, null),
            onLongPressStart: _touch
                ? (d) => _contextMenu(d.globalPosition, null)
                : null,
            child: body,
          ),
        );
        return DragTarget<List<String>>(
          onWillAcceptWithDetails: (d) =>
              !l.isSearch &&
              !Vfs.isRemoteUrl(l.path) &&
              !d.data.every((s) => p.dirname(s) == l.path),
          onAcceptWithDetails: (d) {
            setState(() => _dropHover = false);
            final move = HardwareKeyboard.instance.isShiftPressed;
            widget.actions.transfer(context, d.data, l.path, move: move);
          },
          onMove: (_) => _dropHover ? null : setState(() => _dropHover = true),
          onLeave: (_) => setState(() => _dropHover = false),
          builder: (context, cand, _) => Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: th.listBg, child: view),
              ),
              if (l.loading || l.searching)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (_dropHover && _dropFolder == null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        border: Border.all(color: th.accent, width: 2),
                        borderRadius: BorderRadius.circular(10),
                        color: th.accent.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _placeholder(IconData icon, String title, String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 84, color: th.listFg.withValues(alpha: 0.22)),
          const SizedBox(height: 14),
          Text(
            title,
            style: opusText(
              th,
              size: 20,
              weight: FontWeight.w700,
              color: th.listFg.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: opusText(
              th,
              size: 13.5,
              color: th.listFg.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    ),
  );

  // ------------------------------------------------------------- Liste

  Widget _header() {
    Widget col(
      String label,
      SortKey? k, {
      double? width,
      int flex = 0,
      TextAlign align = TextAlign.left,
    }) {
      final active = k != null && l.sort == k;
      final w = InkWell(
        onTap: k == null ? null : () => l.setSort(k),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            mainAxisAlignment: align == TextAlign.right
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: opusText(
                    th,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: th.listFg.withValues(alpha: active ? 0.9 : 0.55),
                  ),
                ),
              ),
              if (active)
                Icon(
                  l.descending
                      ? Icons.arrow_drop_down_rounded
                      : Icons.arrow_drop_up_rounded,
                  size: 18,
                  color: th.listFg.withValues(alpha: 0.7),
                ),
            ],
          ),
        ),
      );
      return width != null
          ? SizedBox(width: width, child: w)
          : Expanded(flex: flex, child: w);
    }

    final narrow =
        MediaQuery.sizeOf(context).width < 900 || app.config.dualPane;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 2, 14, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: th.light)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 30),
          col(t('name'), SortKey.name, flex: 1),
          if (l.isSearch) col(t('location'), null, width: narrow ? 120 : 200),
          if (app.config.showSizeColumn)
            col(t('size'), SortKey.size, width: 90, align: TextAlign.right),
          if (!narrow) col(t('type'), SortKey.ext, width: 110),
          if (app.config.showDateColumn)
            col(t('modified'), SortKey.date, width: 130),
        ],
      ),
    );
  }

  Widget _list() {
    final narrow =
        MediaQuery.sizeOf(context).width < 900 || app.config.dualPane;
    return Column(
      children: [
        if (!_touch) _header(),
        Expanded(
          child: Scrollbar(
            controller: l.scroll,
            child: ListView.builder(
              controller: l.scroll,
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 24),
              itemExtent: _rowH,
              itemCount: l.entries.length,
              itemBuilder: (context, i) {
                final e = l.entries[i];
                final sel = l.selected.contains(e.path);
                final (icon, color) = fileIcon(e, th);
                final cut =
                    app.clipboard?.cut == true &&
                    app.clipboard!.paths.contains(e.path);
                final dim = e.hidden || cut;
                final fg = th.listFg.withValues(alpha: dim ? 0.55 : 1);
                final sub = th.listFg.withValues(alpha: dim ? 0.4 : 0.6);
                final row = Container(
                  margin: const EdgeInsets.symmetric(vertical: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: _dropFolder == e.path
                        ? th.accent.withValues(alpha: 0.3)
                        : sel
                        ? th.selBg
                        : _hover == i
                        ? th.listFg.withValues(alpha: 0.05)
                        : null,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: _touch ? 30 : 20,
                        color: color.withValues(alpha: dim ? 0.5 : 1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _touch
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: opusText(th, size: 15, color: fg),
                                  ),
                                  Text(
                                    '${e.isDir ? '' : '${Fs.fmtSize(e.size)} · '}${Fs.fmtDate(e.modified)}',
                                    style: opusText(th, size: 12, color: sub),
                                  ),
                                ],
                              )
                            : Text(
                                e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: opusText(
                                  th,
                                  size: 13.5,
                                  color: fg,
                                  weight: e.isLink ? FontWeight.w300 : null,
                                ),
                              ),
                      ),
                      if (!_touch) ...[
                        if (l.isSearch)
                          SizedBox(
                            width: narrow ? 120 : 200,
                            child: Text(
                              e.where == '.' ? '' : e.where ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: opusText(th, size: 12.5, color: sub),
                            ),
                          ),
                        if (app.config.showSizeColumn)
                          SizedBox(
                            width: 90,
                            child: Text(
                              e.isDir
                                  ? (e.dirSize != null
                                        ? Fs.fmtSize(e.dirSize!)
                                        : '')
                                  : Fs.fmtSize(e.size),
                              textAlign: TextAlign.right,
                              style: opusText(th, size: 12.5, color: sub),
                            ),
                          ),
                        if (!narrow)
                          SizedBox(
                            width: 110,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: Text(
                                _typeName(e),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: opusText(th, size: 12.5, color: sub),
                              ),
                            ),
                          ),
                        if (app.config.showDateColumn)
                          SizedBox(
                            width: 130,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: Text(
                                e.kind != null ? '' : Fs.fmtDate(e.modified),
                                maxLines: 1,
                                style: opusText(th, size: 12.5, color: sub),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
                return _interactive(i, e, sel, row);
              },
            ),
          ),
        ),
      ],
    );
  }

  String _typeName(Entry e) {
    if (e.kind == 'share') return t('share');
    if (e.kind?.startsWith('host:') ?? false) return t('computer');
    if (e.isDir) return t('folder');
    final x = e.ext.replaceFirst('.', '').toUpperCase();
    return x.isEmpty ? t('file') : t('fileOfType', {'x': x});
  }

  // ------------------------------------------------------------ Kacheln

  Widget _grid() {
    final size = _touch ? 84.0 : app.config.iconSize;
    final tileW = size + 40;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = ((c.maxWidth - 16) / tileW).floor().clamp(1, 100);
        _gridColumns = cols;
        return Scrollbar(
          controller: l.scroll,
          child: GridView.builder(
            controller: l.scroll,
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: _tileExtent,
            ),
            itemCount: l.entries.length,
            itemBuilder: (context, i) {
              final e = l.entries[i];
              final sel = l.selected.contains(e.path);
              final (icon, color) = fileIcon(e, th);
              final isImg =
                  !e.isDir && Fs.imageExts.contains(e.ext) && !l.isVirtual;
              final cut =
                  app.clipboard?.cut == true &&
                  app.clipboard!.paths.contains(e.path);
              final tile = Container(
                margin: const EdgeInsets.all(3),
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
                decoration: BoxDecoration(
                  color: _dropFolder == e.path
                      ? th.accent.withValues(alpha: 0.3)
                      : sel
                      ? th.selBg
                      : _hover == i
                      ? th.listFg.withValues(alpha: 0.05)
                      : null,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Opacity(
                  opacity: e.hidden || cut ? 0.55 : 1,
                  child: Column(
                    children: [
                      SizedBox(
                        width: size,
                        height: size,
                        child: isImg
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.file(
                                  File(e.path),
                                  fit: BoxFit.cover,
                                  cacheWidth: (size * 2).round(),
                                  filterQuality: FilterQuality.medium,
                                  errorBuilder: (_, _, _) => Icon(
                                    icon,
                                    size: size * 0.8,
                                    color: color,
                                  ),
                                ),
                              )
                            : !e.isDir && !l.isVirtual && Thumbs.available
                            ? _ThumbIcon(
                                path: e.path,
                                size: size,
                                fallback: Icon(
                                  icon,
                                  size: size * 0.82,
                                  color: color,
                                ),
                              )
                            : Icon(icon, size: size * 0.82, color: color),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        e.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: opusText(th, size: 12.5, color: th.listFg),
                      ),
                    ],
                  ),
                ),
              );
              return _interactive(i, e, sel, tile);
            },
          ),
        );
      },
    );
  }

  // ------------------------------------------------- Maus, Ziehen, Ablegen

  Widget _interactive(int i, Entry e, bool sel, Widget child) {
    Widget w = MouseRegion(
      onEnter: (_) => setState(() => _hover = i),
      onExit: (_) => setState(() => _hover = _hover == i ? null : _hover),
      child: Listener(
        onPointerDown: (ev) {
          if (ev.buttons == kMiddleMouseButton && e.isDir) {
            widget.actions.open(context, l, e, newTab: true);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _tap(i),
          onSecondaryTapUp: (d) {
            _tap(i, secondary: true);
            _contextMenu(d.globalPosition, e);
          },
          onLongPressStart: _touch
              ? (d) {
                  if (l.selected.isEmpty) {
                    l.toggle(i);
                  } else {
                    _contextMenu(d.globalPosition, e);
                  }
                }
              : null,
          child: child,
        ),
      ),
    );
    if (e.isDir && !l.isVirtual) {
      final inner = w;
      w = DragTarget<List<String>>(
        onWillAcceptWithDetails: (d) => !d.data.contains(e.path),
        onAcceptWithDetails: (d) {
          setState(() => _dropFolder = null);
          widget.actions.transfer(
            context,
            d.data,
            e.path,
            move: HardwareKeyboard.instance.isShiftPressed,
          );
        },
        onMove: (_) =>
            _dropFolder == e.path ? null : setState(() => _dropFolder = e.path),
        onLeave: (_) => setState(() => _dropFolder = null),
        builder: (_, _, _) => inner,
      );
    }
    if (_touch || e.kind != null) return w;
    final paths = sel ? l.selection.map((x) => x.path).toList() : [e.path];
    final (icon, color) = fileIcon(e, th);
    return Draggable<List<String>>(
      data: paths,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () {
        if (!sel) l.toggle(i, exclusive: true);
      },
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: th.dark ? const Color(0xff3a3a3e) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                paths.length == 1 ? e.name : t('nItems', {'n': paths.length}),
                style: opusText(th, size: 13, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
      child: w,
    );
  }
}

/// Vorschaubild aus dem GNOME-Vorschaucache (PDF, Video, Office …).
class _ThumbIcon extends StatelessWidget {
  const _ThumbIcon({
    required this.path,
    required this.size,
    required this.fallback,
  });
  final String path;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: Thumbs.of(path),
    builder: (context, snap) {
      final t = snap.data;
      if (t == null) return fallback;
      // Wie ein Blatt Papier: heller Rand und weicher Schatten
      return Center(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: size * 0.92,
                maxHeight: size * 0.92,
              ),
              child: Image.file(
                File(t),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
          ),
        ),
      );
    },
  );
}
