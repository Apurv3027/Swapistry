import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AuthContainer extends StatelessWidget {
  const AuthContainer({
    super.key,
    required this.child,
    this.minHeight = 0,
  });

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: const BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(42),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        30,
        28,
        30,
        bottomInset > 0 ? bottomInset + 16 : 28,
      ),
      child: child,
    );
  }
}
