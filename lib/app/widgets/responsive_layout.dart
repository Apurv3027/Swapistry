import 'package:flutter/material.dart';

abstract final class ResponsiveBreakpoints {
  static const double compactPhone = 360;
  static const double tablet = 600;
  static const double wideTablet = 760;

  static double horizontalPadding(double width) {
    if (width < compactPhone) return 16;
    if (width >= tablet) return 32;
    return 24;
  }
}

class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 560,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
