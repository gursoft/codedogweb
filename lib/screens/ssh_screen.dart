import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/ssh_profile.dart';
import '../services/ssh_service.dart';
import '../state/ssh_state.dart';
import '../widgets/common.dart';
import 'ssh_edit_screen.dart';
import 'terminal_screen.dart';

/// Alt menüdeki "SSH" sekmesi: Terminal (komut satırı) üzerinden sunucu yönetimi.
class SshScreen extends StatelessWidget {
  const SshScreen({super.key});

  static void openTerminal(BuildContext context, SshProfile p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => TerminalScreen(profile: p)));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = context.watch<SshState>();
    final profiles = state.profiles;
    final active = profiles.where((p) => state.isActive(p.id)).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'ssh_fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SshEditScreen())),
        icon: const Icon(Icons.add),
        label: Text(s.t('addSsh')),
      ),
      body: profiles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.terminal, size: 64, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(s.t('noSsh'), textAlign: TextAlign.center),
                ]),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 96, top: 8),
              children: [
                if (active.isNotEmpty) ...[
                  _Section(s.t('activeSessions')),
                  for (final p in active) _SshTile(profile: p, active: true),
                  _Section(s.t('sshServers')),
                ],
                for (final p in profiles.where((p) => !state.isActive(p.id))) _SshTile(profile: p, active: false),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
      );
}

class _SshTile extends StatelessWidget {
  const _SshTile({required this.profile, required this.active});
  final SshProfile profile;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final state = context.read<SshState>();
    final conn = state.sessions[profile.id];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: active ? Colors.green.withAlpha(46) : scheme.primaryContainer,
          child: Icon(active ? Icons.terminal : (profile.auth == SshAuth.key ? Icons.key : Icons.terminal_outlined),
              color: active ? Colors.green : scheme.onPrimaryContainer),
        ),
        title: Text(profile.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${profile.user}@${profile.host}:${profile.port}'
          '${active && conn?.status == SshStatus.connecting ? ' · ${s.t('connecting')}' : ''}',
        ),
        onTap: () => SshScreen.openTerminal(context, profile),
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => SshEditScreen(profile: profile)));
            } else if (v == 'close') {
              await state.close(profile.id);
            } else if (v == 'delete') {
              final ok = await confirm(context, s.f('deleteConfirm', [profile.name]), okLabel: s.t('delete'));
              if (ok && context.mounted) await state.remove(profile.id);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'edit', child: Text(s.t('edit'))),
            if (active) PopupMenuItem(value: 'close', child: Text(s.t('sshDisconnect'))),
            PopupMenuItem(value: 'delete', child: Text(s.t('delete'))),
          ],
        ),
      ),
    );
  }
}
