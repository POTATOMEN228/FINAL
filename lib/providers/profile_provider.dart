import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/local_storage.dart';
import '../services/secure_storage_service.dart';

/// Customer profile + the encrypted demo session.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    SecureStorageService? secureStorage,
    UserProfile? initial,
  })  : _secureStorage = secureStorage ?? SecureStorageService(),
        _profile = initial ?? _restoreProfile() ?? const UserProfile();

  final SecureStorageService _secureStorage;
  UserProfile _profile;
  bool _signedIn = false;

  UserProfile get profile => _profile;

  bool get isSignedIn => _signedIn;

  /// Called during bootstrap: checks the Keychain/Keystore for a token.
  Future<void> restoreSession() async {
    final String? token = await _secureStorage.readSession();
    _signedIn = token != null && token.isNotEmpty;
    notifyListeners();
  }

  Future<void> signIn({
    required String email,
    required String name,
  }) async {
    await _secureStorage.saveSession(
      'gz_${DateTime.now().millisecondsSinceEpoch}',
    );
    _signedIn = true;
    _profile = _profile.copyWith(name: name, email: _maskEmail(email));
    notifyListeners();
    await _persist();
  }

  Future<void> signOut() async {
    await _secureStorage.clearSession();
    _signedIn = false;
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile profile) async {
    _profile = profile;
    notifyListeners();
    await _persist();
  }

  Future<void> saveCard({required String holder, required String last4}) =>
      _secureStorage.saveCard(holder: holder, last4: last4);

  static String _maskEmail(String email) {
    final int at = email.indexOf('@');
    if (at <= 1) {
      return email;
    }
    final String name = email.substring(0, at);
    final String domain = email.substring(at);
    final String masked = name.length <= 2
        ? '*' * name.length
        : '${name.substring(0, 2)}${'*' * (name.length - 2)}';
    return '$masked$domain';
  }

  Future<void> _persist() =>
      LocalStorage.write(LocalStorage.profileKey, jsonEncode(_profile.toJson()));

  static UserProfile? _restoreProfile() {
    final String? raw = LocalStorage.read(LocalStorage.profileKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map<dynamic, dynamic>),
      );
    } on Object catch (error) {
      debugPrint('Profile restore failed: $error');
      return null;
    }
  }
}
