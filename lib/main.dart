import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'services/local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Disk is ready before the first frame: theme, cart, wishlist and the
  // cached catalog are all restored here, not after `runApp()`.
  await LocalStorage.init();

  runApp(
    MultiProvider(
      providers: buildProviders(isDark: LocalStorage.isDarkMode),
      child: const GzApp(),
    ),
  );
}
