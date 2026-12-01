import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';

class EmailVerificationView extends GetView<AuthController> {
  const EmailVerificationView({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      headerSubtitle: 'Welcome',
      headerTitle: 'Verify email',
      cardSubtitle: 'Confirm your email address to activate your account',
      footer: TextButton(
        onPressed: controller.logout,
        style: TextButton.styleFrom(
          foregroundColor: AuthColors.subtitleGrey,
        ),
        child: const Text(
          'Back to Log in',
          style: AuthTextStyles.footerAction,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AuthColors.dividerGrey),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  size: 48,
                  color: AuthColors.charcoal,
                ),
                SizedBox(height: 12),
                Text(
                  'We sent a verification link to your inbox. Tap the link and return here to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AuthColors.subtitleGrey,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Obx(
            () => AuthPrimaryButton(
              label: 'I have verified my email',
              isLoading: controller.isLoading.value,
              onPressed: controller.checkEmailVerification,
            ),
          ),
          const SizedBox(height: 14),
          Obx(
            () => SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: controller.isLoading.value
                    ? null
                    : controller.resendVerificationEmail,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AuthColors.secondaryButton,
                  disabledBackgroundColor:
                      AuthColors.secondaryButton.withValues(alpha: 0.6),
                  foregroundColor: AppColors.pureWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Resend verification email',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
