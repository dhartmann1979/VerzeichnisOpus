/// Eingebaute Betrachter: Text, Hex und Bild.
library;

import 'dart:convert';
import 'dart:io';

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../i18n.dart';
import '../models/themes.dart';
import 'effects.dart';

const _maxBytes = 4 * 1024 * 1024;

bool looksLikeText(Uint8List b) {
  final n = b.length < 4096 ? b.length : 4096;
  var bad = 0;
  for (var i = 0; i < n; i++) {
    final c = b[i];
    if (c == 0) return false;
    if (c < 9 || (c > 13 && c < 32)) bad++;
  }
  return n == 0 || bad / n < 0.05;
}

Future<Uint8List> readHead(String path) async {
  final f = await File(path).open();
  try {
    return await f.read(_maxBytes);
  } finally {
    await f.close();
  }
}

class ViewerPage extends StatelessWidget {
  const ViewerPage({
    super.key,
    required this.theme,
    required this.title,
    required this.child,
    this.info = '',
  });
  final NightTheme theme;
  final String title;
  final String info;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final th = theme;
    return Scaffold(
      backgroundColor: th.background,
      body: NightBackground(
        theme: th,
        child: SafeArea(
          child: Column(
            children: [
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
                        icon: Icons.close,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: nightText(th, size: 15, weight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      info,
                      style: nightText(
                        th,
                        size: 12,
                        color: th.listFg.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  decoration: nightFrame(th, fill: th.listBg, recessed: true),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showTextViewer(
  BuildContext context,
  NightTheme th,
  String path,
  Uint8List bytes,
) {
  final text = String.fromCharCodes(bytes).replaceAll('\r\n', '\n');
  String decoded;
  try {
    decoded = utf8.decode(bytes);
  } catch (_) {
    decoded = text; // Latin-1 / Amiga-Zeichensatz
  }
  final lines = decoded.split('\n');
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ViewerPage(
        theme: th,
        title: p.basename(path),
        info: '${lines.length} ${t('lines')}',
        child: Scrollbar(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: lines.length,
            itemBuilder: (_, i) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 52,
                  child: Text(
                    '${i + 1}',
                    textAlign: TextAlign.right,
                    style: nightText(
                      th,
                      size: 12,
                      color: th.accent.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    lines[i],
                    style: nightText(th, size: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> showHexViewer(
  BuildContext context,
  NightTheme th,
  String path,
  Uint8List bytes,
) {
  final rows = (bytes.length + 15) ~/ 16;
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ViewerPage(
        theme: th,
        title: p.basename(path),
        info: '${bytes.length} ${t('bytes')}',
        child: Scrollbar(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: rows,
            itemExtent: 20,
            itemBuilder: (_, r) {
              final start = r * 16;
              final end = (start + 16).clamp(0, bytes.length);
              final hex = StringBuffer();
              final asc = StringBuffer();
              for (var i = start; i < start + 16; i++) {
                if (i < end) {
                  hex.write(bytes[i].toRadixString(16).padLeft(2, '0'));
                  final c = bytes[i];
                  asc.write(c >= 32 && c < 127 ? String.fromCharCode(c) : '.');
                } else {
                  hex.write('  ');
                }
                hex.write(i % 4 == 3 ? '  ' : ' ');
              }
              return Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${start.toRadixString(16).padLeft(8, '0')}  ',
                      style: TextStyle(color: th.accent),
                    ),
                    TextSpan(text: hex.toString()),
                    TextSpan(
                      text: asc.toString(),
                      style: TextStyle(color: th.dirFg),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 13,
                ).copyWith(color: th.listFg),
                maxLines: 1,
              );
            },
          ),
        ),
      ),
    ),
  );
}

Future<void> showImageViewer(
  BuildContext context,
  NightTheme th,
  List<String> images,
  int start,
) {
  final ctrl = PageController(initialPage: start);
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          final idx = ctrl.hasClients
              ? (ctrl.page ?? start.toDouble()).round()
              : start;
          return ViewerPage(
            theme: th,
            title: p.basename(images[idx.clamp(0, images.length - 1)]),
            info: '${idx + 1} / ${images.length}',
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    ctrl.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    ctrl.previousPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    Navigator.pop(context),
              },
              child: Focus(
                autofocus: true,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                  child: PageView.builder(
                    controller: ctrl,
                    itemCount: images.length,
                    onPageChanged: (_) => setState(() {}),
                    itemBuilder: (_, i) => InteractiveViewer(
                      maxScale: 8,
                      child: Center(
                        child: Image.file(
                          File(images[i]),
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) =>
                              Text(t('notImage'), style: nightText(th)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
