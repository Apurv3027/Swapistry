import 'package:flutter/material.dart';

/// Application-wide color palette for Swapistry.
abstract final class AppColors {
  // Core 5-swatch palette
  static const Color midnight = Color(0xFF0D1B2A);
  static const Color oxfordBlue = Color(0xFF1B263B);
  static const Color steelBlue = Color(0xFF415A77);
  static const Color slateBlue = Color(0xFF778DA9);
  static const Color alabaster = Color(0xFFE0E1DD);

  // Semantic roles
  static const Color primary = oxfordBlue;
  static const Color primaryDark = midnight;
  static const Color secondary = steelBlue;
  static const Color accentMuted = slateBlue;
  static const Color border = alabaster;

  static const Color scaffoldBackground = Color(0xFFF6F7F5);
  static const Color surface = Colors.white;
  static const Color surfaceTint = Color(0xFFECEEEB);

  static const Color textPrimary = midnight;
  static const Color textSecondary = steelBlue;
  static const Color textHint = slateBlue;

  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
}
