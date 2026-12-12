import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gz_store/models/user_profile.dart';
import 'package:gz_store/providers/profile_provider.dart';
import 'package:gz_store/services/local_storage.dart';
import 'package:gz_store/services/secure_storage_service.dart';

/// In-memory stand-in for the Keychain/Keystore platform channel.
class _FakeSecureStorage extends SecureStorageService {
  String? token;

  @override
  Future<String?> readSession() async => token;

  @override
  Future<void> saveSession(String value) async => token = value;

  @override
  Future<void> clearSession() async => token = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
  });

  group('ProfileProvider auth state', () {
    test('guest mode is remembered across restarts', () async {
      final _FakeSecureStorage storage = _FakeSecureStorage();
      final ProfileProvider profile = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.signedOut,
      );

      await profile.continueAsGuest();

      expect(profile.status, AuthStatus.guest);
      expect(profile.hasSession, isTrue);
      expect(profile.isSignedIn, isFalse);
      expect(LocalStorage.isGuest, isTrue);

      final ProfileProvider restarted = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.unknown,
      );
      await restarted.restoreSession();

      expect(restarted.status, AuthStatus.guest);
    });

    test('sign in stores a token and a display name', () async {
      final _FakeSecureStorage storage = _FakeSecureStorage();
      final ProfileProvider profile = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.guest,
      );

      await profile.signIn(email: 'artist@example.com', name: '');

      expect(profile.status, AuthStatus.signedIn);
      expect(profile.isSignedIn, isTrue);
      expect(profile.profile.name, 'Artist');
      expect(profile.profile.email, 'artist@example.com');
      expect(profile.profile.accountId, startsWith('ar'));
      expect(profile.profile.accountId, endsWith('@example.com'));
      expect(profile.profile.accountId, isNot(profile.profile.email));
      expect(storage.token, isNotNull);
      expect(LocalStorage.isGuest, isFalse);
    });

    test('sign out clears the session and guest flag', () async {
      final _FakeSecureStorage storage = _FakeSecureStorage();
      final ProfileProvider profile = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.signedOut,
      );
      await profile.signIn(email: 'artist@example.com', name: 'Artist');

      await profile.signOut();

      expect(profile.status, AuthStatus.signedOut);
      expect(profile.hasSession, isFalse);
      expect(storage.token, isNull);
      expect(LocalStorage.isGuest, isFalse);
    });

    test('signing back in keeps the name chosen at sign-up', () async {
      final _FakeSecureStorage storage = _FakeSecureStorage();
      final ProfileProvider profile = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.signedOut,
      );
      await profile.signUp(email: 'jane@example.com', name: 'Jane Doe');
      await profile.signOut();

      await profile.signIn(email: 'jane@example.com', name: '');

      expect(profile.status, AuthStatus.signedIn);
      expect(profile.profile.name, 'Jane Doe');
      expect(profile.profile.email, 'jane@example.com');
      expect(profile.profile.accountId, 'ja**@example.com');
    });

    test('an older masked profile keeps its name and gains a key', () async {
      final _FakeSecureStorage storage = _FakeSecureStorage();
      final ProfileProvider profile = ProfileProvider(
        secureStorage: storage,
        initialStatus: AuthStatus.signedOut,
        initial: const UserProfile(name: 'Jane Doe', email: 'ja**@example.com'),
      );

      await profile.signIn(email: 'jane@example.com', name: '');

      expect(profile.profile.name, 'Jane Doe');
      expect(profile.profile.email, 'jane@example.com');
      expect(profile.profile.accountKey, 'ja**@example.com');
      expect(profile.profile.accountId, 'ja**@example.com');
    });

    test(
      'sign up starts with the default avatar and no inherited data',
      () async {
        final _FakeSecureStorage storage = _FakeSecureStorage();
        final ProfileProvider profile = ProfileProvider(
          secureStorage: storage,
          initialStatus: AuthStatus.signedOut,
          initial: const UserProfile(
            name: 'Previous',
            address: 'Old address',
            avatarPath: '/tmp/old.png',
            ordersCount: 4,
            reviewsCount: 2,
          ),
        );

        await profile.signUp(email: 'new@example.com', name: 'New Artist');

        expect(profile.profile.name, 'New Artist');
        expect(profile.profile.avatar, UserProfile.defaultAvatar);
        expect(profile.profile.avatarPath, isEmpty);
        expect(profile.profile.address, isEmpty);
        expect(profile.profile.ordersCount, 0);
        expect(profile.profile.reviewsCount, 0);
      },
    );
  });
}
