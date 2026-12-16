import 'package:flutter/foundation.dart';

import '../models/ssh_profile.dart';
import '../services/secure_store.dart';
import '../services/ssh_service.dart';

/// SSH profilleri ve açık terminal oturumları.
/// Oturumlar ekrandan çıkınca kapanmaz; SSH sekmesinden geri dönülebilir.
class SshState extends ChangeNotifier {
  final SecureStore _store = SecureStore();
  List<SshProfile> profiles = [];
  final Map<String, SshConnection> sessions = {};

  Future<void> load() async {
    profiles = await _store.loadSshProfiles();
    notifyListeners();
  }

  Future<void> upsert(SshProfile p) async {
    final i = profiles.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      profiles[i] = p;
    } else {
      profiles.add(p);
    }
    await _store.saveSshProfiles(profiles);
    notifyListeners();
  }

  Future<void> remove(String id) async {
    await close(id);
    profiles.removeWhere((x) => x.id == id);
    await _store.saveSshProfiles(profiles);
    notifyListeners();
  }

  /// Sunucu anahtarı onaylanınca profile kalıcı olarak yazılır.
  Future<void> saveHostKey(String profileId, String fingerprint) async {
    final p = profiles.where((x) => x.id == profileId).firstOrNull;
    if (p == null) return;
    p.hostKey = fingerprint;
    await _store.saveSshProfiles(profiles);
    notifyListeners();
  }

  /// Var olan oturumu döner ya da yenisini oluşturur (bağlanmaz).
  SshConnection sessionFor(SshProfile p) {
    final existing = sessions[p.id];
    if (existing != null && existing.status != SshStatus.failed && existing.status != SshStatus.closed) {
      return existing;
    }
    existing?.dispose();
    final c = SshConnection(p)..onHostKeyAccepted = (fp) => saveHostKey(p.id, fp);
    c.addListener(notifyListeners);
    sessions[p.id] = c;
    return c;
  }

  bool isActive(String profileId) => sessions[profileId]?.isActive ?? false;

  Future<void> close(String profileId) async {
    final c = sessions.remove(profileId);
    if (c == null) return;
    c.removeListener(notifyListeners);
    await c.disconnect();
    c.dispose();
    notifyListeners();
  }
}
