import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted Keychain / Keystore access.
///
/// Holds the demo session token and the masked card, so nothing sensitive
/// ever lands in shared_preferences (bonus requirement).
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _kSessionToken = 'gz.session.token';
  static const String _kCardHolder = 'gz.card.holder';
  static const String _kCardLast4 = 'gz.card.last4';

  final FlutterSecureStorage _storage;

  Future<void> saveSession(String token) =>
      _storage.write(key: _kSessionToken, value: token);

  Future<String?> readSession() => _storage.read(key: _kSessionToken);

  Future<void> clearSession() => _storage.delete(key: _kSessionToken);

  Future<void> saveCard({required String holder, required String last4}) async {
    await _storage.write(key: _kCardHolder, value: holder);
    await _storage.write(key: _kCardLast4, value: last4);
  }

  Future<({String holder, String last4})?> readCard() async {
    final String? holder = await _storage.read(key: _kCardHolder);
    final String? last4 = await _storage.read(key: _kCardLast4);
    if (holder == null || last4 == null) {
      return null;
    }
    return (holder: holder, last4: last4);
  }
}
