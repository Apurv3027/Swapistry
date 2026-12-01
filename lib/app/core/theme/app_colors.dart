import 'package:flutter/material.dart';

/// Application-wide "Warm Plum & Champagne" color palette for Swapistry.
///
/// Always reference these tokens (or `Theme.of(context).colorScheme`) instead of
/// hardcoding raw hex values so the entire app and future features stay aligned.
abstract final class AppColors {
  // Core Warm Plum & Champagne palette
  static const Color royalPlum = Color(0xFF321B3B); // Primary buttons & branding
  static const Color mutedPlum = Color(0xFF49304F); // Secondary buttons
  static const Color dustyLavender = Color(0xFFA58BA8); // Muted purple accent
  static const Color paleLavender = Color(0xFFDCD3E5); // Selected chips & soft fill
  static const Color warmBeige = Color(0xFFE9DFD5); // Borders & dividers
  static const Color softIvory = Color(0xFFFAF7F2); // App background
  static const Color pureWhite = Color(0xFFFFFFFF); // Cards & elevated surfaces

  // Text & neutral inks
  static const Color darkPlum = Color(0xFF291D2D); // Main text
  static const Color mutedGrey = Color(0xFF817982); // Secondary text & hints

  // Accent & semantic states
  static const Color champagneGold = Color(0xFFD8B978); // Accent & highlights
  static const Color terracotta = Color(0xFFC98262); // Secondary accent
  static const Color sageGreen = Color(0xFF82958A); // Success states

  // Semantic roles
  static const Color primary = royalPlum;
  static const Color primaryDark = darkPlum;
  static const Color secondary = mutedPlum;
  static const Color tertiary = dustyLavender;
  static const Color accent = champagneGold;
  static const Color accentSecondary = terracotta;
  static const Color accentMuted = mutedGrey;
  static const Color chipSelected = paleLavender;
  static const Color border = warmBeige;

  static const Color scaffoldBackground = softIvory;
  static const Color surface = pureWhite;
  static const Color surfaceTint = paleLavender;

  static const Color textPrimary = darkPlum;
  static const Color textSecondary = mutedGrey;
  static const Color textHint = mutedGrey;

  static const Color error = Color(0xFFC83E3E);
  static const Color warning = terracotta;
  static const Color success = sageGreen;
}
