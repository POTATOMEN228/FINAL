import 'package:flutter/material.dart';

import '../services/local_storage.dart';

/// Owns the light/dark choice. The initial value is read synchronously in
/// `main()` before `runApp`, so the first painted frame already has the
/// right theme.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({required this.isDark});

  bool isDark;

  ThemeMode get themeMode => isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> setDark(bool value) async {
    if (value == isDark) {
      return;
    }
    isDark = value;
    notifyListeners();
    await LocalStorage.setDarkMode(value);
  }

  Future<void> toggle() => setDark(!isDark);
}
