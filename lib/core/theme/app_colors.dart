import 'package:flutter/material.dart';

/// Brand palette lifted from the GZ design system (Figma style guide).
abstract final class AppColors {
  static const Color primary = Color(0xFF4750A1);
  static const Color primaryDark = Color(0xFF2F3570);
  static const Color primarySoft = Color(0xFFC7CBF5);

  static const Color accentGreen = Color(0xFFA7F432);
  static const Color accentOrange = Color(0xFFFFA62B);
  static const Color accentRed = Color(0xFFFF5C5C);

  static const Color textPrimary = Color(0xFF2C2E35);
  static const Color textSecondary = Color(0xFF6B627D);
  static const Color textMuted = Color(0xFF9C9C9C);

  static const Color background = Color(0xFFF9FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFEFEF);

  /// Product photos are exported on a flat #F5F5F5 canvas, so every image
  /// well uses the same colour and the PNG edges disappear into the layout.
  static const Color imageSurface = Color(0xFFF5F5F5);
  static const Color divider = Color(0xFFE6E8EE);
  static const Color grey = Color(0xFF333F48);

  // Dark theme
  static const Color darkBackground = Color(0xFF14151A);
  static const Color darkSurface = Color(0xFF1E2028);
  static const Color darkSurfaceAlt = Color(0xFF272A34);
  static const Color darkDivider = Color(0xFF323641);
  static const Color darkTextPrimary = Color(0xFFF4F5FA);
  static const Color darkTextSecondary = Color(0xFFA6A9BC);
}
