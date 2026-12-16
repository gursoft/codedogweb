import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/ssh_profile.dart';
import '../services/ssh_service.dart';
import '../state/ssh_state.dart';
import '../widgets/common.dart';
import 'terminal_screen.dart';

/// SSH sunucusu ekleme / düzenleme.
class SshEditScreen extends StatefulWidget {
  const SshEditScreen({super.key, this.profile, this.prefill});

  /// Düzenlenecek profil.
  final SshProfile? profile;

  /// Yeni profil için ön doldurma (ör. FTP sunucusundan).
  final SshProfile? prefill;

  @override
  State<SshEditScreen> createState() => _SshEditScreenState();
}

class _SshEditScreenState extends State<SshEditScreen> {
  final _form = GlobalKey<FormState>();
  late final SshProfile? _src = widget.profile ?? widget.prefill;
  late final _name = TextEditingController(text: _src?.name ?? '');
  late final _host = TextEditingController(text: _src?.host ?? '');
  late final _port = TextEditingController(text: '${_src?.port ?? 22}');
  late final _user = TextEditingController(text: _src?.user ?? '');
  late final _pass = TextEditingController(text: _src?.password ?? '');
  late final _key = TextEditingController(text: _src?.privateKey ?? '');
  late final _passphrase = TextEditingController(text: _src?.passphrase ?? '');
  late final _start = TextEditingController(text: _src?.startCommand ?? '');
  late final _commands =
      TextEditingController(text: (_src?.commands ?? SshProfile.defaultCommands).join('\n'));
  late SshAuth _auth = _src?.auth ?? SshAuth.password;
  late String? _hostKey = widget.profile?.hostKey;
  bool _showPass = false;
  bool _testing = false;

  @override
  void dispose() {
    for (final c in [_name, _host, _port, _user, _pass, _key, _passphrase, _start, _commands]) {
      c.dispose();
    }
    super.dispose();
  }

  SshProfile _build() => SshProfile(
        id: widget.profile?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim().isEmpty ? _host.text.trim() : _name.text.trim(),
        host: _host.text.trim(),
        port: int.tryParse(_port.text) ?? 22,
        user: _user.text.trim(),
        auth: _auth,
        password: _pass.text,
        privateKey: _auth == SshAuth.key ? _key.text.trim() : '',
        passphrase: _auth == SshAuth.key ? _passphrase.text : '',
        hostKey: _hostKey,
        startCommand: _start.text.trim(),
        commands: _commands.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      );

  Future<void> _pickKey() async {
    final r = await FilePicker.platform.pickFiles(withData: true);
    if (r == null || r.files.isEmpty) return;
    final f = r.files.single;
    try {
      final bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      if (bytes == null) return;
      setState(() => _key.text = utf8.decode(bytes).trim());
    } catch (e) {
      if (mounted) toast(context, S.of(context).f('error', [e]));
    }
  }

  Future<void> _test() async {
    if (!_form.currentState!.validate()) return;
    final s = S.of(context);
    setState(() => _testing = true);
    try {
      await SshConnection.test(
        _build(),
        (type, fp, known) => confirmHostKey(context, type, fp, known),
        onAccepted: (fp) => _hostKey = fp,
      );
      if (mounted) toast(context, s.t('testOk'));
    } catch (e) {
      if (mounted) toast(context, s.f('connectFail', [e]));
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save({bool open = false}) async {
    if (!_form.currentState!.validate()) return;
    final p = _build();
    await context.read<SshState>().upsert(p);
    if (!mounted) return;
    if (open) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TerminalScreen(profile: p)));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? req(String? v) => (v == null || v.trim().isEmpty) ? s.t('required') : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.profile == null ? s.t('addSsh') : s.t('editSsh')),
        actions: [IconButton(onPressed: _save, icon: const Icon(Icons.check))],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _name, decoration: InputDecoration(labelText: s.t('name'))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _host,
                  validator: req,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(labelText: s.t('host'), hintText: 'example.com / 192.168.1.10'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _port,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(labelText: s.t('port')),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _user,
              validator: req,
              autocorrect: false,
              decoration: InputDecoration(labelText: s.t('user'), hintText: 'root'),
            ),
            const SizedBox(height: 16),
            SegmentedButton<SshAuth>(
              segments: [
                ButtonSegment(value: SshAuth.password, icon: const Icon(Icons.password), label: Text(s.t('password'))),
                ButtonSegment(value: SshAuth.key, icon: const Icon(Icons.key), label: Text(s.t('privateKey'))),
              ],
              selected: {_auth},
              onSelectionChanged: (v) => setState(() => _auth = v.first),
            ),
            const SizedBox(height: 12),
            if (_auth == SshAuth.key) ...[
              TextFormField(
                controller: _key,
                validator: req,
                minLines: 3,
                maxLines: 6,
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: InputDecoration(
                  labelText: s.t('privateKey'),
                  hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                  alignLabelWithHint: true,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickKey,
                  icon: const Icon(Icons.file_open_outlined),
                  label: Text(s.t('loadKeyFile')),
                ),
              ),
              TextFormField(
                controller: _passphrase,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(labelText: s.t('passphrase')),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _pass,
              obscureText: !_showPass,
              autocorrect: false,
              enableSuggestions: false,
              validator: _auth == SshAuth.password ? req : null,
              decoration: InputDecoration(
                labelText: _auth == SshAuth.password ? s.t('password') : s.t('passwordFallback'),
                suffixIcon: IconButton(
                  icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showPass = !_showPass),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _start,
              autocorrect: false,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: InputDecoration(labelText: s.t('startCommand'), hintText: 'cd /var/www/html'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _commands,
              autocorrect: false,
              enableSuggestions: false,
              minLines: 4,
              maxLines: 10,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: InputDecoration(
                labelText: s.t('quickCommands'),
                helperText: s.t('quickCommandsEdit'),
                alignLabelWithHint: true,
              ),
            ),
            if (_hostKey != null) ...[
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(s.t('hostKeySaved')),
                subtitle: Text(_hostKey!, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                trailing: IconButton(
                  tooltip: s.t('hostKeyReset'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _hostKey = null),
                ),
              ),
            ],
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.wifi_tethering),
              label: Text(s.t('testConnection')),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _save(open: true),
              icon: const Icon(Icons.terminal),
              label: Text(s.t('saveAndConnect')),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _save, child: Text(s.t('save'))),
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.lock, size: 16),
              const SizedBox(width: 6),
              Expanded(child: Text(s.t('securityDescSsh'), style: Theme.of(context).textTheme.bodySmall)),
            ]),
          ],
        ),
      ),
    );
  }
}
