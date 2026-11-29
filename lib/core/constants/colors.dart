import 'package:flutter/material.dart';

/// Palet warna Kayutangan Heritage (hijau army + aksen coklat heritage).
/// Seluruh warna yang sebelumnya ditulis langsung (hex) di halaman
/// dikonsolidasikan di sini.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF758557);
  static const Color primaryDark = Color(0xFF334227);
  static const Color primaryDarker = Color(0xFF2E3D22);
  static const Color primaryMuted = Color(0xFF6B7F53);
  static const Color primarySurface = Color(0xFFF1F4EE);
  static const Color primarySurfaceAlt = Color(0xFFE9EFE3);
  static const Color primaryBorder = Color(0xFFDCE4D6);
  static const Color heritageBrown = Color(0xFF8D7B68);
  static const Color accentGold = Color(0xFFFFD54F);
  static const Color accentOrange = Color(0xFFE89A3C);

  // Surface
  static const Color background = Colors.white;
  static const Color surfaceMuted = Color(0xFFF9F9F9);
  static const Color surfaceSubtle = Color(0xFFFAFAFA);
  static const Color fieldBackground = Color(0xFFF9F9F9);
  static const Color fieldBorder = Color(0xFFE2E2E2);
  static const Color border = Color(0xFFEEEEEE);
  static const Color divider = Color(0xFFF1F1F1);

  // Text
  static const Color textPrimary = Color(0xFF1E1E1E);
  static const Color textHeading = Color(0xFF222B18);
  static const Color textBody = Color(0xFF555555);
  static const Color textSecondary = Color(0xFF737373);
  static const Color textMuted = Color(0xFF9E9E9E);
  static const Color textLink = Color(0xFF3B82F6);

  // Status
  static const Color success = Color(0xFF334227);
  static const Color danger = Color(0xFFD32F2F);
  static const Color dangerLight = Color(0xFFE57373);
  static const Color warning = Color(0xFFC2410C);
  static const Color warningSurface = Color(0xFFFFF7ED);
  static const Color info = Color(0xFF4A80E2);
  static const Color star = Color(0xFFFFB800);
  static const Color userLocation = Color(0xFF2563EB);

  // Shadow
  static Color shadow([double opacity = 0.06]) =>
      Colors.black.withValues(alpha: opacity);
}
