import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

abstract final class AuthColors {
  static const Color charcoal = AppColors.oxfordBlue;
  static const Color labelDark = AppColors.midnight;
  static const Color hintGrey = AppColors.slateBlue;
  static const Color subtitleGrey = AppColors.steelBlue;
  static const Color dividerGrey = AppColors.alabaster;
  static const Color errorRed = AppColors.error;
}

abstract final class AuthTextStyles {
  static const TextStyle welcome = TextStyle(
    color: AppColors.alabaster,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
  );

  static const TextStyle headerTitle = TextStyle(
    color: Colors.white,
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
    color: Colors.white,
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
