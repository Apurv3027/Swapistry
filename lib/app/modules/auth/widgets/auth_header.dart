import 'package:flutter/material.dart';

import 'auth_styles.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.height,
    required this.welcomeText,
    required this.title,
    this.showBackButton = false,
  });

  final double height;
  final String welcomeText;
  final String title;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Container(
      height: height,
      width: double.infinity,
      color: AuthColors.charcoal,
      padding: EdgeInsets.only(top: topInset, bottom: 38),
      child: Stack(
        children: [
          if (showBackButton)
            Positioned(
              top: 4,
              left: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  welcomeText,
                  textAlign: TextAlign.center,
                  style: AuthTextStyles.welcome,
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AuthTextStyles.headerTitle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
