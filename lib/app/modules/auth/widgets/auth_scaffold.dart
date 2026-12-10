import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../widgets/responsive_layout.dart';
import 'auth_container.dart';
import 'auth_header.dart';
import 'auth_styles.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.headerSubtitle,
    required this.headerTitle,
    required this.cardSubtitle,
    required this.child,
    this.footer,
    this.showBackButton = false,
  });

  final String headerSubtitle;
  final String headerTitle;
  final String cardSubtitle;
  final Widget child;
  final Widget? footer;
  final bool showBackButton;

  static const Color charcoal = AuthColors.charcoal;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AuthColors.charcoal,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isShortViewport = constraints.maxHeight < 520;
            final headerHeight = isShortViewport
                ? (constraints.maxHeight * 0.25).clamp(120.0, 175.0)
                : (constraints.maxHeight * 0.27).clamp(175.0, 240.0);
            const overlap = 42.0;
            final minContainerHeight =
                (constraints.maxHeight - headerHeight).clamp(0.0, double.infinity);

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Stack(
                  children: [
                    AuthHeader(
                      height: headerHeight + overlap,
                      welcomeText: headerSubtitle,
                      title: headerTitle,
                      showBackButton: showBackButton,
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: headerHeight),
                      child: AuthContainer(
                        minHeight: minContainerHeight,
                        child: ResponsiveCenter(
                          maxWidth: 480,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                cardSubtitle,
                                textAlign: TextAlign.center,
                                style: AuthTextStyles.cardSubtitle,
                              ),
                              const SizedBox(height: 28),
                              child,
                              if (footer != null) ...[
                                const SizedBox(height: 36),
                                footer!,
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
