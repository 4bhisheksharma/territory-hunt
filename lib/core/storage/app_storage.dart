import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key-value storage wrapper backed by [FlutterSecureStorage].
///
/// Values are encrypted at rest (AES-GCM via the Android Keystore and the iOS
/// Keychain), making this suitable for sensitive data such as auth tokens and
/// session info. The public API mirrors a plain key-value store so callers stay
/// decoupled from the underlying secure-storage implementation.
class AppStorage {
  AppStorage._();

  static final AppStorage instance = AppStorage._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  Future<String?> read(String key) {
    return _storage.read(key: key);
  }

  Future<bool> contains(String key) {
    return _storage.containsKey(key: key);
  }

  Future<void> remove(String key) {
    return _storage.delete(key: key);
  }

  Future<void> clear() {
    return _storage.deleteAll();
  }
}
