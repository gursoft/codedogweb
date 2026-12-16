import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:xterm/xterm.dart';

import '../models/ssh_profile.dart';

enum SshStatus { idle, connecting, connected, closed, failed }

/// Sunucu anahtarı kararı: ilk bağlantıda veya anahtar değiştiğinde kullanıcıya sorulur.
/// [known] null ise ilk bağlantıdır; doluysa ve [fingerprint] farklıysa anahtar değişmiştir.
typedef HostKeyPrompt = Future<bool> Function(String type, String fingerprint, String? known);

/// Bir SSH terminal oturumu (SSH - Secure Shell).
/// Bu dosya `dartssh2` ve `xterm` paketlerine dokunan TEK yerdir.
class SshConnection extends ChangeNotifier {
  SshConnection(this.profile) {
    terminal = Terminal(maxLines: 10000);
  }

  final SshProfile profile;
  late final Terminal terminal;

  SshStatus status = SshStatus.idle;
  String? error;
  String title = '';

  SSHClient? _client;
  SSHSession? _session;
  final List<StreamSubscription<dynamic>> _subs = [];

  /// Kullanıcı yeni bir sunucu anahtarını onaylarsa çağrılır (profili kaydetmek için).
  void Function(String fingerprint)? onHostKeyAccepted;

  bool get isActive => status == SshStatus.connecting || status == SshStatus.connected;

  static String formatFingerprint(Uint8List bytes) =>
      'SHA256:${base64.encode(bytes).replaceAll('=', '')}';

  void _set(SshStatus s, [String? err]) {
    status = s;
    error = err;
    notifyListeners();
  }

  /// Bağlanır, kimlik doğrular ve etkileşimli kabuk (shell) açar.
  Future<void> connect({required HostKeyPrompt verifyHostKey}) async {
    if (isActive) return;
    _set(SshStatus.connecting);
    terminal.write('\x1b[36m→ ${profile.user}@${profile.host}:${profile.port}\x1b[0m\r\n');
    try {
      final socket = await SSHSocket.connect(profile.host, profile.port, timeout: const Duration(seconds: 20));

      List<SSHKeyPair>? identities;
      if (profile.auth == SshAuth.key && profile.privateKey.trim().isNotEmpty) {
        identities = SSHKeyPair.fromPem(
          profile.privateKey.trim(),
          profile.passphrase.isEmpty ? null : profile.passphrase,
        );
      }

      final client = SSHClient(
        socket,
        username: profile.user,
        identities: identities,
        onPasswordRequest: profile.password.isEmpty ? null : () => profile.password,
        onVerifyHostKey: (type, fp) async {
          final f = formatFingerprint(fp);
          if (profile.hostKey == f) return true;
          final ok = await verifyHostKey(type, f, profile.hostKey);
          if (ok) {
            profile.hostKey = f;
            onHostKeyAccepted?.call(f);
          }
          return ok;
        },
        keepAliveInterval: const Duration(seconds: 15),
      );
      _client = client;
      await client.authenticated;

      final session = await client.shell(
        pty: SSHPtyConfig(
          width: terminal.viewWidth,
          height: terminal.viewHeight,
        ),
      );
      _session = session;

      terminal.onOutput = (data) => session.write(utf8.encode(data));
      terminal.onResize = (w, h, pw, ph) => session.resizeTerminal(w, h, pw, ph);
      terminal.onTitleChange = (t) {
        title = t;
        notifyListeners();
      };

      _subs.add(session.stdout
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(terminal.write));
      _subs.add(session.stderr
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(terminal.write));

      unawaited(session.done.then((_) => _onClosed()).catchError((Object e) => _onClosed(e)));
      unawaited(client.done.then((_) => _onClosed()).catchError((Object e) => _onClosed(e)));

      _set(SshStatus.connected);
      if (profile.startCommand.trim().isNotEmpty) run(profile.startCommand.trim());
    } catch (e) {
      final msg = describeError(e);
      terminal.write('\r\n\x1b[31m✖ $msg\x1b[0m\r\n');
      await _cleanup();
      _set(SshStatus.failed, msg);
    }
  }

  /// Sadece bağlantı + kimlik doğrulama testi (kabuk açmaz).
  static Future<void> test(SshProfile profile, HostKeyPrompt verifyHostKey,
      {void Function(String fp)? onAccepted}) async {
    try {
      final socket = await SSHSocket.connect(profile.host, profile.port, timeout: const Duration(seconds: 20));
      final client = SSHClient(
        socket,
        username: profile.user,
        identities: profile.auth == SshAuth.key && profile.privateKey.trim().isNotEmpty
            ? SSHKeyPair.fromPem(profile.privateKey.trim(), profile.passphrase.isEmpty ? null : profile.passphrase)
            : null,
        onPasswordRequest: profile.password.isEmpty ? null : () => profile.password,
        onVerifyHostKey: (type, fp) async {
          final f = formatFingerprint(fp);
          if (profile.hostKey == f) return true;
          final ok = await verifyHostKey(type, f, profile.hostKey);
          if (ok) onAccepted?.call(f);
          return ok;
        },
      );
      try {
        await client.authenticated;
      } finally {
        client.close();
      }
    } catch (e) {
      throw describeError(e);
    }
  }

  static String describeError(Object e) {
    if (e is SSHAuthError) return 'Kimlik doğrulama başarısız / Authentication failed';
    if (e is SSHHostkeyError) return 'Sunucu anahtarı reddedildi / Host key rejected';
    if (e is SSHKeyDecodeError) return 'Özel anahtar okunamadı / Invalid private key: ${e.message}';
    if (e is TimeoutException) return 'Zaman aşımı / Timeout';
    return e.toString();
  }

  /// Komutu yazar ve Enter'a basar.
  void run(String command) {
    final s = _session;
    if (s == null) return;
    s.write(utf8.encode('$command\r'));
  }

  /// Ctrl + harf (ör. Ctrl+C = 3).
  void ctrl(String letter) {
    final code = letter.toLowerCase().codeUnitAt(0);
    terminal.charInput(code, ctrl: true);
  }

  void key(TerminalKey k) => terminal.keyInput(k);

  void type(String text) => terminal.textInput(text);

  void paste(String text) => terminal.paste(text);

  void _onClosed([Object? e]) {
    if (status == SshStatus.closed || status == SshStatus.failed) return;
    terminal.write('\r\n\x1b[33m■ Bağlantı kapandı / Connection closed\x1b[0m\r\n');
    _cleanup();
    _set(SshStatus.closed, e == null ? null : describeError(e));
  }

  Future<void> _cleanup() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    try {
      _session?.close();
    } catch (_) {}
    try {
      _client?.close();
    } catch (_) {}
    _session = null;
    _client = null;
    terminal.onOutput = null;
    terminal.onResize = null;
  }

  Future<void> disconnect() async {
    await _cleanup();
    if (status != SshStatus.failed) _set(SshStatus.closed);
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }
}
