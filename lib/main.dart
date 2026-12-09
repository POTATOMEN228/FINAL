import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/profile_provider.dart';
import 'services/local_storage.dart';
import 'services/secure_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Disk is ready before the first frame: theme, cart, wishlist and the
  // cached catalog are all restored here, not after `runApp()`.
  await LocalStorage.init();

  // Resolve the auth gate before the first frame too, so a signed-in shopper
  // never sees the welcome screen flash on a cold start.
  final SecureStorageService secureStorage = SecureStorageService();
  String? token;
  try {
    token = await secureStorage.readSession();
  } on Object catch (error) {
    debugPrint('Session restore skipped: $error');
  }
  final AuthStatus initialAuth = token != null && token.isNotEmpty
      ? AuthStatus.signedIn
      : LocalStorage.isGuest
          ? AuthStatus.guest
          : AuthStatus.signedOut;

  runApp(
    MultiProvider(
      providers: buildProviders(
        isDark: LocalStorage.isDarkMode,
        initialAuth: initialAuth,
      ),
      child: const GzApp(),
    ),
  );
}
