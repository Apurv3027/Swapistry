import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_colors.dart';

/// Standardized feedback snackbars aligned with Swapistry's palette.
abstract final class AppSnackbar {
  static void success(String title, String message) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.sageGreen,
      foregroundColor: AppColors.pureWhite,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  static void info(String title, String message) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.champagneGold,
      foregroundColor: AppColors.darkPlum,
      icon: Icons.info_outline_rounded,
    );
  }

  static void warning(
    String title,
    String message, {
    Widget? mainButton,
  }) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.terracotta,
      foregroundColor: AppColors.pureWhite,
      icon: Icons.warning_amber_rounded,
      mainButton: mainButton,
    );
  }

  static void error(String title, String message) {
    _show(
      title: title,
      message: message,
      backgroundColor: AppColors.error,
      foregroundColor: AppColors.pureWhite,
      icon: Icons.error_outline_rounded,
    );
  }

  static void _show({
    required String title,
    required String message,
    required Color backgroundColor,
    required Color foregroundColor,
    required IconData icon,
    Widget? mainButton,
  }) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: backgroundColor,
      colorText: foregroundColor,
      margin: const EdgeInsets.all(14),
      borderRadius: 14,
      icon: Icon(icon, color: foregroundColor),
      mainButton: mainButton is TextButton ? mainButton : null,
      duration: const Duration(seconds: 4),
    );
  }
}
