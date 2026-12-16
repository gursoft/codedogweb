import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:xterm/xterm.dart';

import '../l10n/strings.dart';
import '../models/ssh_profile.dart';
import '../services/ssh_service.dart';
import '../state/ssh_state.dart';
import '../widgets/common.dart';

/// Sunucu anahtarı onayı (ilk bağlantı / anahtar değişmiş).
Future<bool> confirmHostKey(BuildContext context, String type, String fingerprint, String? known) async {
  final s = S.of(context);
  final changed = known != null;
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: Icon(changed ? Icons.gpp_bad_outlined : Icons.verified_user_outlined,
          color: changed ? Theme.of(ctx).colorScheme.error : null),
      title: Text(s.t(changed ? 'hostKeyChanged' : 'hostKeyNew')),
      content: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(s.t(changed ? 'hostKeyChangedDesc' : 'hostKeyNewDesc')),
          const SizedBox(height: 12),
          Text(type, style: Theme.of(ctx).textTheme.labelMedium),
          SelectableText(fingerprint, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          if (changed) ...[
            const SizedBox(height: 8),
            Text(s.t('hostKeyOld'), style: Theme.of(ctx).textTheme.labelMedium),
            SelectableText(known ?? '', style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
        FilledButton(
          style: changed ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(s.t(changed ? 'hostKeyTrustAnyway' : 'hostKeyTrust')),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// SSH terminali: sunucuyu komut satırından yönetmek için.
class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key, required this.profile});
  final SshProfile profile;

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  late SshConnection _conn;
  final _termController = TerminalController();
  final _focus = FocusNode();
  double _fontSize = 13;
  bool _ctrlBar = false;

  @override
  void initState() {
    super.initState();
    _conn = context.read<SshState>().sessionFor(widget.profile);
    _conn.addListener(_onChange);
    if (_conn.status == SshStatus.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
    }
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _connect() async {
    await _conn.connect(verifyHostKey: (type, fp, known) => confirmHostKey(context, type, fp, known));
    if (mounted) _focus.requestFocus();
  }

  Future<void> _reconnect() async {
    final state = context.read<SshState>();
    _conn.removeListener(_onChange);
    await state.close(widget.profile.id);
    _conn = state.sessionFor(widget.profile);
    _conn.addListener(_onChange);
    setState(() {});
    await _connect();
  }

  Future<void> _disconnect() async {
    final s = S.of(context);
    final ok = await confirm(context, s.t('sshDisconnectConfirm'), okLabel: s.t('sshDisconnect'));
    if (!ok || !mounted) return;
    _conn.removeListener(_onChange);
    await context.read<SshState>().close(widget.profile.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _conn.removeListener(_onChange);
    _termController.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text;
    if (t != null && t.isNotEmpty) _conn.paste(t);
  }

  void _copy() {
    final sel = _termController.selection;
    if (sel == null) return;
    final text = _conn.terminal.buffer.getText(sel);
    Clipboard.setData(ClipboardData(text: text));
    _termController.clearSelection();
    toast(context, S.of(context).t('copied'));
  }

  void _quickCommands() {
    final s = S.of(context);
    final cmds = widget.profile.commands;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, scroll) => ListView(
          controller: scroll,
          children: [
            ListTile(
              title: Text(s.t('quickCommands'), style: Theme.of(ctx).textTheme.titleMedium),
              subtitle: Text(s.t('quickCommandsHint')),
            ),
            for (final c in cmds)
              ListTile(
                dense: true,
                leading: const Icon(Icons.chevron_right),
                title: Text(c, style: const TextStyle(fontFamily: 'monospace')),
                onTap: () {
                  Navigator.pop(ctx);
                  _conn.run(c);
                  _focus.requestFocus();
                },
                onLongPress: () {
                  Navigator.pop(ctx);
                  _conn.type(c);
                  _focus.requestFocus();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final status = _conn.status;
    final statusText = switch (status) {
      SshStatus.connecting => s.t('connecting'),
      SshStatus.connected => _conn.title.isNotEmpty ? _conn.title : s.t('sshConnected'),
      SshStatus.failed => _conn.error ?? s.t('sshFailed'),
      SshStatus.closed => s.t('sshClosed'),
      SshStatus.idle => '',
    };

    return Scaffold(
      backgroundColor: const Color(0xFF111725),
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.profile.name, overflow: TextOverflow.ellipsis),
          Row(children: [
            Icon(Icons.circle,
                size: 9,
                color: switch (status) {
                  SshStatus.connected => Colors.greenAccent,
                  SshStatus.connecting => Colors.amber,
                  SshStatus.failed => scheme.error,
                  _ => Colors.grey,
                }),
            const SizedBox(width: 6),
            Expanded(
              child: Text(statusText, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ]),
        actions: [
          IconButton(tooltip: s.t('quickCommands'), onPressed: _quickCommands, icon: const Icon(Icons.bolt)),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'paste':
                  _paste();
                case 'copy':
                  _copy();
                case 'bigger':
                  setState(() => _fontSize = (_fontSize + 1).clamp(8.0, 24.0));
                case 'smaller':
                  setState(() => _fontSize = (_fontSize - 1).clamp(8.0, 24.0));
                case 'reconnect':
                  _reconnect();
                case 'disconnect':
                  _disconnect();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'paste', child: ListTile(leading: const Icon(Icons.paste), title: Text(s.t('paste')))),
              PopupMenuItem(value: 'copy', child: ListTile(leading: const Icon(Icons.copy), title: Text(s.t('copySelection')))),
              PopupMenuItem(value: 'bigger', child: ListTile(leading: const Icon(Icons.text_increase), title: Text(s.t('fontBigger')))),
              PopupMenuItem(value: 'smaller', child: ListTile(leading: const Icon(Icons.text_decrease), title: Text(s.t('fontSmaller')))),
              PopupMenuItem(value: 'reconnect', child: ListTile(leading: const Icon(Icons.refresh), title: Text(s.t('sshReconnect')))),
              PopupMenuItem(value: 'disconnect', child: ListTile(leading: const Icon(Icons.link_off), title: Text(s.t('sshDisconnect')))),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: TerminalView(
              _conn.terminal,
              controller: _termController,
              focusNode: _focus,
              autofocus: true,
              textStyle: TerminalStyle(fontSize: _fontSize),
              keyboardType: TextInputType.visiblePassword, // otomatik düzeltme / büyük harf kapalı
              deleteDetection: true,
              padding: const EdgeInsets.all(4),
            ),
          ),
          if (status == SshStatus.failed || status == SshStatus.closed)
            Material(
              color: scheme.surfaceContainerHigh,
              child: ListTile(
                leading: const Icon(Icons.refresh),
                title: Text(s.t('sshReconnect')),
                onTap: _reconnect,
              ),
            ),
          _keyBar(context),
        ]),
      ),
    );
  }

  Widget _keyBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget key(String label, VoidCallback onTap, {bool active = false}) => InkWell(
          onTap: () {
            onTap();
            _focus.requestFocus();
          },
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minWidth: 42),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            color: active ? scheme.primaryContainer : null,
            child: Text(label, style: const TextStyle(fontFamily: 'monospace', fontSize: 15)),
          ),
        );

    final row = _ctrlBar
        ? [
            key('Ctrl ✕', () => setState(() => _ctrlBar = false), active: true),
            for (final l in ['C', 'D', 'Z', 'L', 'A', 'E', 'R', 'U', 'K', 'W', 'X', 'O', 'S', 'Q', 'B', 'F'])
              key('^$l', () {
                _conn.ctrl(l);
                setState(() => _ctrlBar = false);
              }),
          ]
        : [
            key('Esc', () => _conn.key(TerminalKey.escape)),
            key('Tab', () => _conn.key(TerminalKey.tab)),
            key('Ctrl', () => setState(() => _ctrlBar = true)),
            key('↑', () => _conn.key(TerminalKey.arrowUp)),
            key('↓', () => _conn.key(TerminalKey.arrowDown)),
            key('←', () => _conn.key(TerminalKey.arrowLeft)),
            key('→', () => _conn.key(TerminalKey.arrowRight)),
            key('Home', () => _conn.key(TerminalKey.home)),
            key('End', () => _conn.key(TerminalKey.end)),
            key('PgUp', () => _conn.key(TerminalKey.pageUp)),
            key('PgDn', () => _conn.key(TerminalKey.pageDown)),
            for (final c in ['|', '/', '~', '-', '_', r'$', '&', '>', '<', ';', '*', '"', "'", '`', '\\', '{', '}', '[', ']'])
              key(c, () => _conn.type(c)),
          ];

    return Material(
      color: scheme.surfaceContainer,
      child: SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: row),
      ),
    );
  }
}
