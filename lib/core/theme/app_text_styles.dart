import 'package:flutter/material.dart';

import 'app_colors.dart';

/// GZ uses two families:
///  * Manrope — the interface font (full Cyrillic, geometric).
///  * Urbanist — the brand/display font used for the logo, PALLET and
///    category names (Latin only, exactly as in the mockup).
abstract final class AppFonts {
  static const String body = 'Manrope';
  static const String display = 'Urbanist';
}

abstract final class AppTextStyles {
  static const TextStyle logo = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
    height: 1,
  );

  static const TextStyle display = TextStyle(
    fontFamily: AppFonts.display,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 1.1,
  );

  static TextStyle h1(BuildContext context) => TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.15,
    color: Theme.of(context).colorScheme.onSurface,
  );

  static TextStyle h2(BuildContext context) => TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: Theme.of(context).colorScheme.onSurface,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.textSecondary,
  );

  static const TextStyle price = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    height: 1.1,
  );

  static const TextStyle button = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );
}
