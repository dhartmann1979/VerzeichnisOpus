/// Button-Editor: Bänke und QuickButtons frei gestalten oder aus Vorlagen laden.
library;

import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models/buttons.dart';
import '../models/commands.dart';
import '../models/templates.dart';
import '../models/themes.dart';
import '../state/app_state.dart';
import 'button_bank.dart';
import 'dialogs.dart';
import 'effects.dart';
import 'modern/widgets.dart';

const palette = <int>[
  0xff000000,
  0xffffffff,
  0xff0055aa,
  0xffff8800,
  0xffaaaaaa,
  0xff555555,
  0xffcc3333,
  0xff33aa55,
  0xff22aacc,
  0xff8844cc,
  0xffeecc22,
  0xffff4f8b,
  0xff00f0ff,
  0xffff2bd6,
  0xff3d6dff,
  0xff1a0d40,
];

class ButtonEditorPage extends StatefulWidget {
  const ButtonEditorPage({
    super.key,
    required this.app,
    this.initialTemplates = false,
  });
  final AppState app;
  final bool initialTemplates;

  @override
  State<ButtonEditorPage> createState() => _ButtonEditorPageState();
}

class _ButtonEditorPageState extends State<ButtonEditorPage> {
  int bankIdx = 0;
  int? sel = 0;

  AppState get app => widget.app;
  List<ButtonBank> get banks => app.config.banks;
  ButtonBank? get bank =>
      banks.isEmpty ? null : banks[bankIdx.clamp(0, banks.length - 1)];

  @override
  void initState() {
    super.initState();
    bankIdx = app.config.activeBank.clamp(
      0,
      banks.isEmpty ? 0 : banks.length - 1,
    );
    if (widget.initialTemplates) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _templates());
    }
  }

  void _change(VoidCallback f) {
    app.updateConfig((_) => f());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final th = app.theme;
        final b = bank;
        return Scaffold(
          backgroundColor: th.background,
          body: NightBackground(
            theme: th,
            child: SafeArea(
              child: Column(
                children: [
                  _bar(th),
                  _bankTabs(th),
                  if (b != null) ...[
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(6),
                      decoration: nightFrame(th),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t('editHint'),
                            style: nightText(
                              th,
                              size: 12,
                              color: th.listFg.withValues(alpha: .75),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ButtonBankView(
                            theme: th,
                            bank: b,
                            height: app.config.buttonHeight,
                            editMode: true,
                            selectedIndex: sel,
                            onPress: (i, _, _) => setState(() => sel = i),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _tool(
                                th,
                                Icons.add,
                                t('addButton'),
                                () => _change(() {
                                  b.buttons.add(
                                    ButtonDef(label: 'Neu', command: 'nop'),
                                  );
                                  sel = b.buttons.length - 1;
                                }),
                              ),
                              _tool(
                                th,
                                Icons.view_column,
                                '${t('columns')}: ${b.columns}  −',
                                () => _change(
                                  () =>
                                      b.columns = (b.columns - 1).clamp(1, 16),
                                ),
                              ),
                              _tool(
                                th,
                                Icons.view_column,
                                '${t('columns')}: ${b.columns}  +',
                                () => _change(
                                  () =>
                                      b.columns = (b.columns + 1).clamp(1, 16),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: sel != null && sel! < b.buttons.length
                          ? _ButtonForm(
                              key: ValueKey(
                                '${b.hashCode}-$sel-${b.buttons[sel!].hashCode}',
                              ),
                              theme: th,
                              button: b.buttons[sel!],
                              onChanged: () => _change(() {}),
                              onMove: (d) => _change(() {
                                final i = sel!,
                                    j = (i + d).clamp(0, b.buttons.length - 1);
                                final x = b.buttons.removeAt(i);
                                b.buttons.insert(j, x);
                                sel = j;
                              }),
                              onDuplicate: () => _change(() {
                                b.buttons.insert(
                                  sel! + 1,
                                  b.buttons[sel!].copy(),
                                );
                                sel = sel! + 1;
                              }),
                              onDelete: () => _change(() {
                                b.buttons.removeAt(sel!);
                                sel = b.buttons.isEmpty
                                    ? null
                                    : (sel! - 1).clamp(0, b.buttons.length - 1);
                              }),
                            )
                          : const SizedBox(),
                    ),
                  ] else
                    const Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tool(
    NightTheme th,
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? bg,
    Color? fg,
  }) => SizedBox(
    width: 170,
    child: NightButton(
      theme: th,
      label: label,
      icon: icon,
      onTap: onTap,
      bg: bg,
      fg: fg,
      height: 28,
    ),
  );

  Widget _bar(NightTheme th) => windowDrag(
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
              t('editButtons'),
              style: nightText(th, size: 18, weight: FontWeight.bold),
            ),
          ),
          SizedBox(
            width: 170,
            child: NightButton(
              theme: th,
              label: t('templates'),
              icon: Icons.auto_awesome,
              bg: th.accent,
              fg: th.accent.computeLuminance() > .45
                  ? Colors.black
                  : Colors.white,
              onTap: _templates,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _bankTabs(NightTheme th) => Container(
    margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    padding: const EdgeInsets.all(4),
    decoration: nightFrame(th),
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${t('banks')}: ', style: nightText(th, color: th.accent)),
        for (var i = 0; i < banks.length; i++)
          SizedBox(
            width: 130,
            child: NightButton(
              theme: th,
              label: banks[i].name,
              bg: i == bankIdx ? th.accent : null,
              fg: i == bankIdx
                  ? (th.accent.computeLuminance() > .45
                        ? Colors.black
                        : Colors.white)
                  : null,
              height: 26,
              onTap: () => setState(() {
                bankIdx = i;
                sel = banks[i].buttons.isEmpty ? null : 0;
              }),
            ),
          ),
        SizedBox(
          width: 36,
          child: NightButton(
            theme: th,
            label: '',
            icon: Icons.add,
            height: 26,
            tooltip: t('addBank'),
            onTap: () async {
              final name = await askText(
                context,
                th,
                t('addBank'),
                initial: '${t('bank')} ${banks.length + 1}',
              );
              if (name == null || name.isEmpty) return;
              _change(() {
                banks.add(ButtonBank(name: name, columns: 8));
                bankIdx = banks.length - 1;
                sel = null;
              });
            },
          ),
        ),
        SizedBox(
          width: 36,
          child: NightButton(
            theme: th,
            label: '',
            icon: Icons.edit,
            height: 26,
            tooltip: t('renameBank'),
            onTap: () async {
              final b = bank;
              if (b == null) return;
              final name = await askText(
                context,
                th,
                t('renameBank'),
                initial: b.name,
              );
              if (name != null && name.isNotEmpty) _change(() => b.name = name);
            },
          ),
        ),
        SizedBox(
          width: 36,
          child: NightButton(
            theme: th,
            label: '',
            icon: Icons.delete_outline,
            height: 26,
            tooltip: t('deleteBank'),
            onTap: () async {
              final b = bank;
              if (b == null || banks.length <= 1) return;
              if (!await confirm(context, th, t('deleteBank'), '${b.name}?')) {
                return;
              }
              _change(() {
                banks.remove(b);
                bankIdx = 0;
                app.config.activeBank = 0;
                sel = 0;
              });
            },
          ),
        ),
      ],
    ),
  );

  Future<void> _templates() async {
    final th = app.theme;
    final tpl = await showDialog<BankTemplate>(
      context: context,
      builder: (ctx) => NightDialog(
        theme: th,
        title: t('templates'),
        width: 760,
        actions: [dlgButton(th, t('cancel'), () => Navigator.pop(ctx))],
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final x in Templates.all)
                GestureDetector(
                  onTap: () => Navigator.pop(ctx, x),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(8),
                    decoration: nightFrame(th, fill: th.listBg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          x.name(lang),
                          style: nightText(
                            th,
                            size: 15,
                            color: th.accent,
                            weight: FontWeight.bold,
                          ),
                        ),
                        Text(x.desc(lang), style: nightText(th, size: 12)),
                        const SizedBox(height: 6),
                        IgnorePointer(
                          child: ButtonBankView(
                            theme: th,
                            bank: x.build().first,
                            height: 22,
                            scale: .8,
                            onPress: (_, _, _) {},
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (tpl == null || !mounted) return;
    final mode = await choose<String>(
      context,
      th,
      t('loadTemplate'),
      t('templateAsk', {'name': tpl.name(lang)}),
      [
        (t('cancel'), ''),
        (t('templateAppend'), 'append'),
        (t('templateReplace'), 'replace'),
      ],
    );
    if (mode == null || mode.isEmpty) return;
    _change(() {
      final fresh = tpl.build();
      if (mode == 'replace') {
        banks
          ..clear()
          ..addAll(fresh);
        bankIdx = 0;
        app.config.activeBank = 0;
      } else {
        banks.addAll(fresh);
        bankIdx = banks.length - fresh.length;
      }
      sel = 0;
    });
  }
}

class _ButtonForm extends StatelessWidget {
  const _ButtonForm({
    super.key,
    required this.theme,
    required this.button,
    required this.onChanged,
    required this.onMove,
    required this.onDuplicate,
    required this.onDelete,
  });

  final NightTheme theme;
  final ButtonDef button;
  final VoidCallback onChanged;
  final void Function(int delta) onMove;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final th = theme;
    final b = button;
    InputDecoration deco(String label, [String hint = '']) => InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      labelStyle: nightText(
        th,
        size: 12,
        color: th.listFg.withValues(alpha: .7),
      ),
      hintStyle: nightText(
        th,
        size: 12,
        color: th.listFg.withValues(alpha: .4),
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: th.listFg.withValues(alpha: .3)),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: th.accent),
      ),
    );

    Widget commandPicker(
      String title,
      String value,
      ValueChanged<String> on,
      String arg,
      ValueChanged<String> onArg,
    ) {
      final info = Commands.byId[value];
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: nightFrame(th, fill: th.listBg, recessed: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: nightText(th, size: 13, color: th.accent)),
            DropdownButton<String>(
              value: value.isEmpty
                  ? ''
                  : (Commands.byId.containsKey(value) ? value : 'nop'),
              isExpanded: true,
              dropdownColor: th.panel.withValues(alpha: 1),
              style: nightText(th),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text('—', style: nightText(th)),
                ),
                for (final c in Commands.all)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      '${c.name(lang)}   (${c.id})',
                      style: nightText(th),
                    ),
                  ),
              ],
              onChanged: (v) => on(v ?? ''),
            ),
            if (info != null)
              Text(
                info.desc(lang),
                style: nightText(
                  th,
                  size: 11,
                  color: th.listFg.withValues(alpha: .7),
                ),
              ),
            if (info != null && info.takesArg)
              TextFormField(
                initialValue: arg,
                style: nightText(th),
                cursorColor: th.accent,
                decoration: deco(t('argument'), info.argHint(lang)),
                onChanged: onArg,
              ),
          ],
        ),
      );
    }

    Widget colorRow(String label, int? value, ValueChanged<int?> on) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: nightText(th, size: 13)),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                GestureDetector(
                  onTap: () => on(null),
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: value == null
                            ? th.accent
                            : th.listFg.withValues(alpha: .3),
                        width: value == null ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      t('themeDefault'),
                      style: nightText(th, size: 11),
                    ),
                  ),
                ),
                for (final c in palette)
                  GestureDetector(
                    onTap: () => on(c),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Color(c),
                        border: Border.all(
                          color: value == c ? th.accent : Colors.black54,
                          width: value == c ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(4),
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: nightFrame(th),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t('editButton'),
                      style: nightText(
                        th,
                        size: 15,
                        color: th.accent,
                        weight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text('${t('preview')}: ', style: nightText(th, size: 12)),
                  SizedBox(
                    width: 140,
                    child: NightButton(
                      theme: th,
                      label: b.label,
                      bg: b.bg != null ? Color(b.bg!) : null,
                      fg: b.fg != null ? Color(b.fg!) : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth > 700;
                  final fields = [
                    TextFormField(
                      initialValue: b.label,
                      style: nightText(th),
                      cursorColor: th.accent,
                      decoration: deco(t('label')),
                      onChanged: (v) {
                        b.label = v;
                        onChanged();
                      },
                    ),
                    TextFormField(
                      initialValue: b.tooltip,
                      style: nightText(th),
                      cursorColor: th.accent,
                      decoration: deco(t('tooltip')),
                      onChanged: (v) {
                        b.tooltip = v;
                        onChanged();
                      },
                    ),
                  ];
                  return wide
                      ? Row(
                          children: [
                            Expanded(child: fields[0]),
                            const SizedBox(width: 12),
                            Expanded(child: fields[1]),
                          ],
                        )
                      : Column(children: fields);
                },
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, c) {
                  final left = commandPicker(
                    t('leftClick'),
                    b.command,
                    (v) {
                      b.command = v.isEmpty ? 'nop' : v;
                      onChanged();
                    },
                    b.arg,
                    (v) {
                      b.arg = v;
                      onChanged();
                    },
                  );
                  final right = commandPicker(
                    t('rightClick'),
                    b.rightCommand,
                    (v) {
                      b.rightCommand = v;
                      onChanged();
                    },
                    b.rightArg,
                    (v) {
                      b.rightArg = v;
                      onChanged();
                    },
                  );
                  return c.maxWidth > 700
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 8),
                            Expanded(child: right),
                          ],
                        )
                      : Column(
                          children: [left, const SizedBox(height: 8), right],
                        );
                },
              ),
              const SizedBox(height: 8),
              Text(
                t('colors'),
                style: nightText(th, size: 13, color: th.accent),
              ),
              colorRow(t('background'), b.bg, (v) {
                b.bg = v;
                onChanged();
              }),
              colorRow(t('foreground'), b.fg, (v) {
                b.fg = v;
                onChanged();
              }),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  SizedBox(
                    width: 150,
                    child: NightButton(
                      theme: th,
                      label: t('moveLeft'),
                      icon: Icons.chevron_left,
                      onTap: () => onMove(-1),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: NightButton(
                      theme: th,
                      label: t('moveRight'),
                      icon: Icons.chevron_right,
                      onTap: () => onMove(1),
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: NightButton(
                      theme: th,
                      label: t('duplicate'),
                      icon: Icons.copy,
                      onTap: onDuplicate,
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: NightButton(
                      theme: th,
                      label: t('delete'),
                      icon: Icons.delete,
                      bg: th.destColor,
                      fg: Colors.white,
                      onTap: onDelete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
