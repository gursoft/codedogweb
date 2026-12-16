import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../editor/code_editor.dart';
import '../editor/language.dart';
import '../editor/languages.dart';
import '../editor/libraries.dart';
import '../editor/syntax_controller.dart';
import '../l10n/strings.dart';
import '../services/ftp_service.dart';
import '../state/settings.dart';
import '../widgets/common.dart';

/// Uzak dosya bilgisi: kaydedince sunucuya geri yüklenir.
class RemoteTarget {
  RemoteTarget(this.ftp, this.dir, this.name);
  final FtpService ftp;
  final String dir;
  final String name;
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.file, this.remote});

  final File file;
  final RemoteTarget? remote;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  SyntaxController? _controller;
  List<LibraryDef> _libs = const [];
  Timer? _libTimer;
  final _undo = UndoHistoryController();
  final _focus = FocusNode();
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await widget.file.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!mounted) return;
      final settings = context.read<SettingsState>();
      final name = widget.remote?.name ?? p.basename(widget.file.path);
      setState(() {
        _controller = SyntaxController(
          text: text,
          colors: settings.colorsFor(Theme.of(context).brightness),
          language: Languages.detect(name, text),
          fontSize: settings.fontSize,
        );
        _libs = Libraries.detect(text);
      });
    } catch (_) {
      if (mounted) setState(() => _error = S.of(context).t('binaryFile'));
    }
  }

  /// Yazmayı bıraktıktan kısa süre sonra kütüphaneleri yeniden algılar.
  void _scheduleLibraryScan() {
    _libTimer?.cancel();
    _libTimer = Timer(const Duration(milliseconds: 1200), () {
      final c = _controller;
      if (c == null || !mounted) return;
      final libs = Libraries.detect(c.text);
      if (libs.map((l) => l.id).join(',') != _libs.map((l) => l.id).join(',')) {
        setState(() => _libs = libs);
      }
    });
  }

  Future<void> _chooseLanguage() async {
    final c = _controller;
    if (c == null) return;
    final s = S.of(context);
    final picked = await showModalBottomSheet<LanguageDef>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, scroll) => ListView(
          controller: scroll,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(s.t('language_mode'), style: Theme.of(ctx).textTheme.titleMedium),
            ),
            for (final l in Languages.menu)
              ListTile(
                dense: true,
                leading: Icon(l.id == c.language.id ? Icons.radio_button_checked : Icons.radio_button_off),
                title: Text(l.name),
                subtitle: l.extensions.isEmpty ? null : Text(l.extensions.take(6).map((e) => '.$e').join('  ')),
                onTap: () => Navigator.pop(ctx, l),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => c.language = picked);
  }

  void _showLibraries() {
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(s.t('detectedLibs'), style: Theme.of(ctx).textTheme.titleMedium),
            ),
            if (_libs.isEmpty)
              Padding(padding: const EdgeInsets.all(16), child: Text(s.t('noLibs'))),
            for (final l in _libs)
              ListTile(
                leading: const Icon(Icons.extension_outlined),
                title: Text(l.name),
                subtitle: Text(s.f('libInfo', [
                  l.words.length + l.classes.length + l.members.values.fold<int>(0, (a, b) => a + b.length) + l.cssClasses.length,
                  l.snippets.length,
                ])),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _libTimer?.cancel();
    _controller?.dispose();
    _undo.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = S.of(context);
    final c = _controller;
    if (c == null) return;
    setState(() => _saving = true);
    try {
      await widget.file.writeAsString(c.text, flush: true);
      final r = widget.remote;
      if (r != null) await r.ftp.uploadAs(widget.file, r.dir, r.name);
      if (!mounted) return;
      setState(() => _dirty = false);
      toast(context, s.t(r != null ? 'savedRemote' : 'saved'));
    } catch (e) {
      if (mounted) toast(context, s.f('error', [e]));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _find() async {
    final s = S.of(context);
    final c = _controller;
    if (c == null) return;
    final q = await askText(context, s.t('find'), s.t('find'));
    if (q == null || q.isEmpty) return;
    final from = c.selection.isValid ? c.selection.end : 0;
    var i = c.text.indexOf(q, from);
    if (i < 0) i = c.text.indexOf(q);
    if (i < 0) return;
    c.selection = TextSelection(baseOffset: i, extentOffset: i + q.length);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = context.watch<SettingsState>();
    final title = widget.remote?.name ?? p.basename(widget.file.path);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirm(context, s.t('unsaved'), okLabel: s.t('discard'));
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Row(children: [
            FileTypeIcon(name: title, isDir: false, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_dirty ? '● ' : ''}$title', overflow: TextOverflow.ellipsis),
                  Text(
                    [
                      if (_controller != null) _controller!.language.name,
                      if (_libs.isNotEmpty) _libs.map((l) => l.name).join(', '),
                      if (widget.remote != null) '${widget.remote!.ftp.profile.name}:${widget.remote!.dir}',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ]),
          actions: [
            ValueListenableBuilder<UndoHistoryValue>(
              valueListenable: _undo,
              builder: (_, v, __) => Row(children: [
                IconButton(
                  tooltip: s.t('undo'),
                  onPressed: v.canUndo ? _undo.undo : null,
                  icon: const Icon(Icons.undo),
                ),
                IconButton(
                  tooltip: s.t('redo'),
                  onPressed: v.canRedo ? _undo.redo : null,
                  icon: const Icon(Icons.redo),
                ),
              ]),
            ),
            PopupMenuButton<String>(
              tooltip: s.t('more'),
              onSelected: (v) {
                if (v == 'find') _find();
                if (v == 'lang') _chooseLanguage();
                if (v == 'libs') _showLibraries();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'find', child: ListTile(leading: const Icon(Icons.search), title: Text(s.t('find')))),
                PopupMenuItem(value: 'lang', child: ListTile(leading: const Icon(Icons.translate), title: Text(s.t('language_mode')))),
                PopupMenuItem(
                  value: 'libs',
                  child: ListTile(
                    leading: Badge(
                      isLabelVisible: _libs.isNotEmpty,
                      label: Text('${_libs.length}'),
                      child: const Icon(Icons.extension_outlined),
                    ),
                    title: Text(s.t('detectedLibs')),
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: s.t('save'),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(widget.remote != null ? Icons.cloud_upload_outlined : Icons.save_outlined),
            ),
          ],
        ),
        body: _error != null
            ? Center(child: Text(_error!))
            : _controller == null
                ? const Center(child: CircularProgressIndicator())
                : CodeEditor(
                    controller: _controller!,
                    undoController: _undo,
                    focusNode: _focus,
                    settings: settings,
                    brightness: Theme.of(context).brightness,
                    libraries: _libs,
                    onChanged: () {
                      _scheduleLibraryScan();
                      if (!_dirty) setState(() => _dirty = true);
                    },
                  ),
      ),
    );
  }
}
