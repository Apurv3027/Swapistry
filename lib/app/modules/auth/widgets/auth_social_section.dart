import 'package:flutter/material.dart';

import 'auth_styles.dart';
import 'google_sign_in_button.dart';

class AuthSocialSection extends StatelessWidget {
  const AuthSocialSection({
    super.key,
    required this.googleLabel,
    required this.onGooglePressed,
  });

  final String googleLabel;
  final VoidCallback? onGooglePressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          children: [
            Expanded(child: Divider(color: AuthColors.dividerGrey)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or',
                style: TextStyle(
                  color: AuthColors.subtitleGrey,
                  fontSize: 12.5,
                ),
              ),
            ),
            Expanded(child: Divider(color: AuthColors.dividerGrey)),
          ],
        ),
        const SizedBox(height: 16),
        GoogleSignInButton(
          label: googleLabel,
          onPressed: onGooglePressed,
        ),
      ],
    );
  }
}

class AuthFooterPrompt extends StatelessWidget {
  const AuthFooterPrompt({
    super.key,
    required this.prompt,
    required this.actionText,
    required this.onTap,
  });

  final String prompt;
  final String actionText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: AuthTextStyles.footerText),
        GestureDetector(
          onTap: onTap,
          child: Text(actionText, style: AuthTextStyles.footerAction),
        ),
      ],
    );
  }
}
