import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/local_storage.dart';
import '../services/secure_storage_service.dart';

/// Where the shopper stands in the authentication flow.
///
/// * [unknown] — the session has not been checked yet (only used by tests
///   and by `ProfileProvider` when bootstrapped without a status).
/// * [signedOut] — first launch or after an explicit sign out: the welcome
///   screen is shown.
/// * [guest] — browsing without an account; buying requires a sign in.
/// * [signedIn] — encrypted session token present, full access.
enum AuthStatus { unknown, signedOut, guest, signedIn }

/// Customer profile + the encrypted demo session.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    SecureStorageService? secureStorage,
    UserProfile? initial,
    AuthStatus initialStatus = AuthStatus.unknown,
  }) : _secureStorage = secureStorage ?? SecureStorageService(),
       _profile = initial ?? _restoreProfile() ?? const UserProfile(),
       _status = initialStatus;

  final SecureStorageService _secureStorage;
  UserProfile _profile;
  AuthStatus _status;

  UserProfile get profile => _profile;

  AuthStatus get status => _status;

  bool get isSignedIn => _status == AuthStatus.signedIn;

  bool get isGuest => _status == AuthStatus.guest;

  /// Signed in **or** browsing as a guest — the app itself is unlocked.
  bool get hasSession =>
      _status == AuthStatus.signedIn || _status == AuthStatus.guest;

  /// Called during bootstrap when the initial status was not resolved in
  /// `main()`: checks the Keychain/Keystore for a token, then the guest flag.
  Future<void> restoreSession() async {
    final String? token = await _secureStorage.readSession();
    if (token != null && token.isNotEmpty) {
      _status = AuthStatus.signedIn;
    } else if (LocalStorage.isGuest) {
      _status = AuthStatus.guest;
    } else {
      _status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  /// Guests can browse everything; the buy actions call [ensureSignedIn]
  /// before they let a purchase through.
  Future<void> continueAsGuest() async {
    _status = AuthStatus.guest;
    await LocalStorage.setGuest(true);
    notifyListeners();
  }

  Future<void> signIn({required String email, required String name}) async {
    await _secureStorage.saveSession(
      'gz_${DateTime.now().millisecondsSinceEpoch}',
    );
    await LocalStorage.setGuest(false);
    _status = AuthStatus.signedIn;

    final String normalizedEmail = email.trim();
    final String maskedEmail = _maskEmail(normalizedEmail);
    final String typedName = name.trim();
    // Signing back in with the same address keeps the name the shopper chose
    // at sign-up instead of replacing it with the email local part.
    final bool sameAccount =
        _profile.accountId == maskedEmail && _profile.name.isNotEmpty;
    _profile = _profile.copyWith(
      name: typedName.isNotEmpty
          ? typedName
          : sameAccount
          ? _profile.name
          : _nameFromEmail(normalizedEmail),
      email: normalizedEmail,
      accountKey: maskedEmail,
    );
    notifyListeners();
    await _persist();
  }

  /// Creates a clean local account: the display name from the form, the
  /// bundled default avatar and no inherited address/history. Cart, wishlist
  /// and orders are cleared by the caller.
  Future<void> signUp({required String email, required String name}) async {
    await _secureStorage.saveSession(
      'gz_${DateTime.now().millisecondsSinceEpoch}',
    );
    await LocalStorage.setGuest(false);
    _status = AuthStatus.signedIn;

    final String normalizedEmail = email.trim();
    final String typedName = name.trim();
    _profile = UserProfile(
      name: typedName.isEmpty ? _nameFromEmail(normalizedEmail) : typedName,
      email: normalizedEmail,
      accountKey: _maskEmail(normalizedEmail),
    );
    notifyListeners();
    await _persist();
  }

  /// Clears the encrypted token and the guest flag. The router listens to
  /// this provider and returns to the welcome screen immediately.
  Future<void> signOut() async {
    await _secureStorage.clearSession();
    await LocalStorage.setGuest(false);
    _status = AuthStatus.signedOut;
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

  /// Signing in from the checkout guard has no name field, so the local
  /// part of the email becomes a friendly display name ("artist" → "Artist").
  static String _nameFromEmail(String email) {
    final String local = email.trim().split('@').first;
    final String cleaned = local.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    if (cleaned.isEmpty) {
      return 'Customer';
    }
    return cleaned
        .split(' ')
        .where((String part) => part.isNotEmpty)
        .map((String part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  Future<void> _persist() => LocalStorage.write(
    LocalStorage.profileKey,
    jsonEncode(_profile.toJson()),
  );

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
