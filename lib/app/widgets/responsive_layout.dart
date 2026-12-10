import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class ResponsiveBreakpoints {
  static const double compactPhone = 360;
  static const double tablet = 600;
  static const double wideTablet = 760;
  static const double largeDesktop = 1024;
  static const double sheetMaxWidth = 680;

  static bool isCompact(double width) => width < compactPhone;
  static bool isTablet(double width) => width >= tablet;
  static bool isWideTablet(double width) => width >= wideTablet;
  static bool isLandscape(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height;
  }

  static double horizontalPadding(double width) {
    if (width < compactPhone) return 16;
    if (width >= largeDesktop) return 40;
    if (width >= tablet) return 32;
    return 24;
  }

  static double contentMaxWidth(
    double width, {
    double phoneMax = 620,
    double tabletMax = 880,
    double desktopMax = 1080,
  }) {
    if (width >= largeDesktop) return desktopMax;
    if (width >= tablet) return tabletMax;
    return phoneMax;
  }

  /// Safely bounds bottom sheet height so landscape and split-screen viewports
  /// never overflow while tall screens remain comfortably capped.
  static double adaptiveSheetHeight(
    BuildContext context, {
    double ratio = 0.88,
    double maxHeight = 760,
  }) {
    final media = MediaQuery.of(context);
    final usableHeight = (media.size.height -
            media.padding.vertical -
            media.viewInsets.bottom)
        .clamp(0.0, double.infinity);
    return math.min(usableHeight * ratio, maxHeight);
  }

  static BoxConstraints sheetConstraints([double maxWidth = sheetMaxWidth]) =>
      BoxConstraints(maxWidth: maxWidth);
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

/// Renders cards as a single column on phones and a balanced multi-column grid
/// on tablets/desktops without unbounded height errors inside scroll views.
class ResponsiveCardGrid extends StatelessWidget {
  const ResponsiveCardGrid({
    super.key,
    required this.children,
    this.spacing = 14,
    this.twoColumnBreakpoint = 660,
    this.threeColumnBreakpoint = 1040,
    this.allowThreeColumns = false,
  });

  final List<Widget> children;
  final double spacing;
  final double twoColumnBreakpoint;
  final double threeColumnBreakpoint;
  final bool allowThreeColumns;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final columns = (allowThreeColumns && maxWidth >= threeColumnBreakpoint)
            ? 3
            : (maxWidth >= twoColumnBreakpoint ? 2 : 1);

        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) SizedBox(height: spacing),
              ],
            ],
          );
        }

        final tileWidth =
            ((maxWidth - (spacing * (columns - 1))) / columns)
                .clamp(0.0, double.infinity);

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((child) => SizedBox(width: tileWidth, child: child))
              .toList(),
        );
      },
    );
  }
}

/// Shows 4 summary tiles side-by-side on regular/tablet widths and 2x2 on
/// narrow phones (< 380dp) or high text-scale devices so labels never clip.
class ResponsiveSummaryStrip extends StatelessWidget {
  const ResponsiveSummaryStrip({
    super.key,
    required this.children,
    this.spacing = 8,
    this.fourColumnBreakpoint = 380,
  });

  final List<Widget> children;
  final double spacing;
  final double fourColumnBreakpoint;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final effectiveBreakpoint =
            textScale > 1.15 ? fourColumnBreakpoint + 80 : fourColumnBreakpoint;
        final columns = constraints.maxWidth >= effectiveBreakpoint
            ? math.min(4, children.length)
            : math.min(2, children.length);
        final tileWidth =
            ((constraints.maxWidth - (spacing * (columns - 1))) / columns)
                .clamp(0.0, double.infinity);

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((child) => SizedBox(width: tileWidth, child: child))
              .toList(),
        );
      },
    );
  }
}
