import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

abstract final class AuthColors {
  static const Color charcoal = AppColors.royalPlum;
  static const Color secondaryButton = AppColors.mutedPlum;
  static const Color labelDark = AppColors.darkPlum;
  static const Color hintGrey = AppColors.mutedGrey;
  static const Color subtitleGrey = AppColors.mutedGrey;
  static const Color dividerGrey = AppColors.warmBeige;
  static const Color errorRed = AppColors.error;
}

abstract final class AuthTextStyles {
  static const TextStyle welcome = TextStyle(
    color: AppColors.paleLavender,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
  );

  static const TextStyle headerTitle = TextStyle(
    color: AppColors.pureWhite,
    fontSize: 29,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle cardSubtitle = TextStyle(
    color: AuthColors.subtitleGrey,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle fieldLabel = TextStyle(
    color: AuthColors.labelDark,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle fieldHint = TextStyle(
    color: AuthColors.hintGrey,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle primaryButton = TextStyle(
    color: AppColors.pureWhite,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle footerText = TextStyle(
    color: AuthColors.subtitleGrey,
    fontSize: 12.5,
  );

  static const TextStyle footerAction = TextStyle(
    color: AuthColors.labelDark,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
  );
}
