/// Darstellung einer Dateiliste mit Kopfzeile, Spalten und Statuszeile.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/themes.dart';
import '../services/fs.dart';
import '../state/app_state.dart';
import '../state/lister.dart';
import 'effects.dart';
import 'night_icon.dart';

bool get isTouchPlatform => Platform.isAndroid || Platform.isIOS;

class ListerView extends StatefulWidget {
  const ListerView({
    super.key,
    required this.app,
    required this.index,
    required this.onActivate,
    required this.onDrop,
  });

  final AppState app;
  final int index;
  final void Function(ListerState lister, Entry e) onActivate;
  final void Function(int targetIndex, List<String> paths, bool move) onDrop;

  @override
  State<ListerView> createState() => _ListerViewState();
}

class _ListerViewState extends State<ListerView> {
  late final TextEditingController _path;
  final FocusNode _pathFocus = FocusNode();
  DateTime _lastTap = DateTime(0);
  int _lastTapIndex = -1;
  bool _dropHover = false;

  ListerState get lister => widget.app.listers[widget.index];

  @override
  void initState() {
    super.initState();
    _path = TextEditingController(text: lister.path);
    lister.addListener(_sync);
  }

  void _sync() {
    if (!_pathFocus.hasFocus && _path.text != lister.path) {
      _path.text = lister.path;
    }
  }

  @override
  void dispose() {
    lister.removeListener(_sync);
    _path.dispose();
    _pathFocus.dispose();
    super.dispose();
  }

  void _tap(int i) {
    final app = widget.app;
    app.setSource(widget.index);
    final e = lister.entries[i];
    final now = DateTime.now();
    final keys = HardwareKeyboard.instance;
    final singleClickMode = isTouchPlatform || !app.config.doubleClickOpen;
    if (singleClickMode) {
      if (e.isDir) {
        widget.onActivate(lister, e);
      } else {
        lister.toggle(i);
      }
      return;
    }
    final isDouble =
        i == _lastTapIndex &&
        now.difference(_lastTap) < const Duration(milliseconds: 400);
    _lastTap = now;
    _lastTapIndex = i;
    if (isDouble) {
      _lastTapIndex = -1;
      lister.toggle(i); // erste Auswahl zurücknehmen
      widget.onActivate(lister, e);
      return;
    }
    lister.toggle(i, range: keys.isShiftPressed);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final th = app.theme;
    final scale = app.config.uiScale;
    final rowH = 22.0 * scale;
    return ListenableBuilder(
      listenable: lister,
      builder: (context, _) {
        final isSrc = app.source == widget.index;
        final st = lister.stats;
        return DragTarget<List<String>>(
          onWillAcceptWithDetails: (d) {
            final ok =
                d.data.isNotEmpty &&
                !d.data.any((s) => File(s).parent.path == lister.path);
            setState(() => _dropHover = ok);
            return ok;
          },
          onLeave: (_) => setState(() => _dropHover = false),
          onAcceptWithDetails: (d) {
            setState(() => _dropHover = false);
            widget.onDrop(
              widget.index,
              d.data,
              HardwareKeyboard.instance.isShiftPressed,
            );
          },
          builder: (context, _, _) => GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: (_) => app.setSource(widget.index),
            child: Container(
              margin: const EdgeInsets.all(3),
              decoration: nightFrame(
                th,
                fill: th.panel,
                highlight: isSrc || _dropHover,
              ),
              padding: const EdgeInsets.all(4),
              child: Column(
                children: [
                  _header(th, isSrc, scale),
                  const SizedBox(height: 4),
                  _columns(th, scale),
                  Expanded(
                    child: Container(
                      decoration: nightFrame(
                        th,
                        fill: th.listBg,
                        recessed: true,
                      ),
                      child: _list(th, rowH, scale),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      t('status', {
                        'sd': st.selDirs,
                        'd': st.dirs,
                        'sf': st.selFiles,
                        'f': st.files,
                        'sb': Fs.fmtSize(st.selBytes),
                        'b': Fs.fmtSize(st.bytes),
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nightText(
                        th,
                        size: 11 * scale,
                        color: th.listFg.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(NightTheme th, bool isSrc, double scale) {
    final badgeColor = isSrc ? th.srcColor : th.destColor;
    return Row(
      children: [
        GestureDetector(
          onTap: () => widget.app.setSource(widget.index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 64 * scale,
            height: 24 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(th.radius / 2),
              boxShadow: th.bevel == BevelStyle.neon
                  ? [BoxShadow(color: badgeColor, blurRadius: 10)]
                  : null,
            ),
            child: Text(
              isSrc ? t('source') : t('dest'),
              style: nightText(
                th,
                size: 12 * scale,
                color: _contrast(badgeColor),
                weight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        _miniButton(
          th,
          Icons.arrow_back,
          lister.history.isEmpty ? null : lister.back,
          scale,
        ),
        _miniButton(th, Icons.arrow_upward, lister.parent, scale),
        const SizedBox(width: 4),
        Expanded(
          child: Container(
            height: 24 * scale,
            decoration: nightFrame(th, fill: th.listBg, recessed: true),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.centerLeft,
            child: TextField(
              controller: _path,
              focusNode: _pathFocus,
              style: nightText(th, size: 13 * scale),
              cursorColor: th.accent,
              decoration: const InputDecoration.collapsed(hintText: ''),
              onSubmitted: (v) => lister.open(v),
            ),
          ),
        ),
        if (lister.loading)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: th.accent,
              ),
            ),
          ),
      ],
    );
  }

  Widget _miniButton(
    NightTheme th,
    IconData icon,
    VoidCallback? onTap,
    double scale,
  ) => Padding(
    padding: const EdgeInsets.only(right: 2),
    child: SizedBox(
      width: 26 * scale,
      child: NightButton(
        theme: th,
        label: '',
        icon: icon,
        onTap: onTap,
        height: 24 * scale,
        dense: true,
      ),
    ),
  );

  Widget _columns(NightTheme th, double scale) {
    final cfg = widget.app.config;
    Widget col(
      String label,
      SortKey k, {
      int flex = 0,
      double? width,
      TextAlign align = TextAlign.left,
    }) {
      final active = lister.sort == k;
      final text = Text(
        '$label${active ? (lister.descending ? ' ▼' : ' ▲') : ''}',
        textAlign: align,
        maxLines: 1,
        style: nightText(
          th,
          size: 11 * scale,
          color: active ? th.accent : th.listFg.withValues(alpha: 0.7),
        ),
      );
      final w = InkWell(onTap: () => lister.setSort(k), child: text);
      return width != null
          ? SizedBox(width: width, child: w)
          : Expanded(flex: flex, child: w);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 2),
      child: Row(
        children: [
          col(t('name'), SortKey.name, flex: 1),
          if (cfg.showSizeColumn)
            col(
              t('size'),
              SortKey.size,
              width: 74 * scale,
              align: TextAlign.right,
            ),
          if (cfg.showDateColumn) const SizedBox(width: 10),
          if (cfg.showDateColumn)
            col(t('modified'), SortKey.date, width: 110 * scale),
        ],
      ),
    );
  }

  Widget _list(NightTheme th, double rowH, double scale) {
    if (lister.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            t('noAccess', {'e': lister.error}),
            textAlign: TextAlign.center,
            style: nightText(th, color: th.destColor),
          ),
        ),
      );
    }
    if (lister.entries.isEmpty) {
      return Center(
        child: Text(
          t('emptyDir'),
          style: nightText(th, color: th.listFg.withValues(alpha: 0.5)),
        ),
      );
    }
    final cfg = widget.app.config;
    return Scrollbar(
      controller: lister.scroll,
      child: ListView.builder(
        controller: lister.scroll,
        itemExtent: rowH,
        itemCount: lister.entries.length,
        itemBuilder: (context, i) {
          final e = lister.entries[i];
          final sel = lister.selected.contains(e.path);
          final fg = sel ? th.selFg : (e.isDir ? th.dirFg : th.listFg);
          final row = Container(
            color: sel ? th.selBg : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                NightIcon(
                  _iconFor(e),
                  size: 13 * scale,
                  color: fg.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: nightText(
                      th,
                      size: 13 * scale,
                      color: fg,
                      weight: e.isDir ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                if (cfg.showSizeColumn)
                  SizedBox(
                    width: 74 * scale,
                    child: Text(
                      e.isDir
                          ? (e.dirSize != null
                                ? Fs.fmtSize(e.dirSize!)
                                : '<DIR>')
                          : Fs.fmtSize(e.size),
                      textAlign: TextAlign.right,
                      style: nightText(
                        th,
                        size: 12 * scale,
                        color: fg.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                if (cfg.showDateColumn) const SizedBox(width: 10),
                if (cfg.showDateColumn)
                  SizedBox(
                    width: 110 * scale,
                    child: Text(
                      Fs.fmtDate(e.modified),
                      maxLines: 1,
                      style: nightText(
                        th,
                        size: 12 * scale,
                        color: fg.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
              ],
            ),
          );
          final tappable = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _tap(i),
            onLongPress: isTouchPlatform ? () => lister.toggle(i) : null,
            child: row,
          );
          if (isTouchPlatform) return tappable;
          final paths = sel
              ? lister.selection.map((x) => x.path).toList()
              : [e.path];
          return Draggable<List<String>>(
            data: paths,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: nightFrame(th, fill: th.selBg, highlight: true),
                child: Text(
                  paths.length == 1 ? e.name : '${paths.length} ×',
                  style: nightText(
                    th,
                    color: th.selFg,
                    weight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            child: tappable,
          );
        },
      ),
    );
  }

  IconData _iconFor(Entry e) {
    if (e.isDir) return e.isLink ? Icons.folder_special : Icons.folder;
    if (Fs.imageExts.contains(e.ext)) return Icons.image_outlined;
    switch (e.ext) {
      case '.zip' ||
          '.lha' ||
          '.lzh' ||
          '.7z' ||
          '.rar' ||
          '.gz' ||
          '.xz' ||
          '.tar' ||
          '.adf':
        return Icons.archive_outlined;
      case '.mp3' || '.wav' || '.ogg' || '.flac' || '.mod' || '.8svx':
        return Icons.music_note_outlined;
      case '.mp4' || '.mkv' || '.avi' || '.mov':
        return Icons.movie_outlined;
      case '.txt' || '.md' || '.readme' || '.doc' || '.guide' || '.pdf':
        return Icons.description_outlined;
      case '.dart' ||
          '.c' ||
          '.h' ||
          '.py' ||
          '.js' ||
          '.json' ||
          '.yaml' ||
          '.sh' ||
          '.rexx':
        return Icons.code;
    }
    return Icons.insert_drive_file_outlined;
  }
}

Color _contrast(Color c) =>
    c.computeLuminance() > 0.45 ? Colors.black : Colors.white;
