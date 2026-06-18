import 'package:territory_hunt/core/storage/app_storage.dart';

import '../model/auth_session.dart';

/// Persists the signed-in [AuthSession] (token + profile) in secure storage.
class SessionStorage {
  SessionStorage({AppStorage? storage})
      : _storage = storage ?? AppStorage.instance;

  final AppStorage _storage;

  static const String _sessionKey = 'auth_session';

  Future<void> save(AuthSession session) {
    return _storage.write(_sessionKey, session.toJson());
  }

  Future<AuthSession?> read() async {
    final raw = await _storage.read(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AuthSession.fromJson(raw);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<bool> hasSession() => _storage.contains(_sessionKey);

  Future<void> clear() => _storage.remove(_sessionKey);
}
