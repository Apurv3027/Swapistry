import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/responsive_layout.dart';
import '../controllers/intro_controller.dart';

class IntroView extends GetView<IntroController> {
  const IntroView({super.key});

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenWidth = screenSize.width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;
    final isShortViewport = screenSize.height < 640;
    final maxWidth = ResponsiveBreakpoints.contentMaxWidth(
      screenWidth,
      phoneMax: 580,
      tabletMax: 840,
      desktopMax: 980,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(height: isShortViewport ? 4 : 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: ResponsiveCenter(
                  maxWidth: maxWidth,
                  child: _buildTopBar(isCompact: isCompact),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: PageView.builder(
                  controller: controller.pageController,
                  onPageChanged: controller.onPageChanged,
                  itemCount: IntroController.slides.length,
                  itemBuilder: (context, index) {
                    final slide = IntroController.slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final innerWidth =
                            (constraints.maxWidth - (horizontalPad * 2))
                                .clamp(0.0, double.infinity);
                        final useSplitLayout = innerWidth >= 600;
                        final isShort = constraints.maxHeight < 460;

                        return Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            6,
                            horizontalPad,
                            6,
                          ),
                          child: ResponsiveCenter(
                            maxWidth: maxWidth,
                            child: SizedBox(
                              height: (constraints.maxHeight - 12).clamp(
                                0.0,
                                double.infinity,
                              ),
                              child: useSplitLayout
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          flex: 5,
                                          child: _buildIllustrationCard(
                                            slide,
                                            isCompact: isCompact,
                                            isShort: isShort,
                                            maxSvgHeight:
                                                (constraints.maxHeight * 0.56)
                                                    .clamp(96.0, 210.0),
                                          ),
                                        ),
                                        const SizedBox(width: 24),
                                        Expanded(
                                          flex: 6,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: SizedBox(
                                              width:
                                                  ((innerWidth.clamp(0.0, maxWidth)) *
                                                          (6 / 11)) -
                                                      14,
                                              child: _buildSlideDetails(
                                                slide,
                                                isCompact: isCompact || isShort,
                                                centered: false,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: _buildIllustrationCard(
                                            slide,
                                            isCompact: isCompact,
                                            isShort: isShort,
                                            maxSvgHeight:
                                                (constraints.maxHeight * 0.28)
                                                    .clamp(72.0, 180.0),
                                          ),
                                        ),
                                        SizedBox(
                                          height: isShort
                                              ? 8
                                              : (isCompact ? 10 : 14),
                                        ),
                                        _buildSlideDetails(
                                          slide,
                                          isCompact: isCompact || isShort,
                                          centered: true,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              SizedBox(height: isShortViewport ? 4 : 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: ResponsiveCenter(
                  maxWidth: maxWidth,
                  child: _buildBottomControls(
                    isCompact: isCompact,
                    isShortViewport: isShortViewport,
                  ),
                ),
              ),
              SizedBox(height: isShortViewport ? 8 : (isCompact ? 12 : 18)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar({required bool isCompact}) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.champagneGold.withValues(alpha: 0.55),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/app_logo.png',
              width: isCompact ? 30 : 34,
              height: isCompact ? 30 : 34,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  'Swapistry',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.royalPlum,
                    fontSize: isCompact ? 16.5 : 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paleLavender.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${controller.currentPage.value + 1}/${IntroController.slides.length}',
                    style: const TextStyle(
                      color: AppColors.royalPlum,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: controller.finishIntro,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.mutedPlum,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
          child: const Text(
            'Skip',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIllustrationCard(
    IntroSlide slide, {
    required bool isCompact,
    required bool isShort,
    required double maxSvgHeight,
  }) {
    final verticalPad = (isShort || isCompact) ? 8.0 : 14.0;
    final gapHeight = (isShort || isCompact) ? 6.0 : 10.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 18,
        vertical: verticalPad,
      ),
      decoration: AppDecorations.card(radius: 24, withShadow: true).copyWith(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.pureWhite,
            AppColors.paleLavender.withValues(alpha: 0.34),
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, cardConstraints) {
          final hasBoundedHeight = cardConstraints.maxHeight.isFinite;
          final badgeAndSpacing = (verticalPad * 2) + 22 + gapHeight;
          final rawFit = hasBoundedHeight
              ? (cardConstraints.maxHeight - badgeAndSpacing)
                  .clamp(0.0, maxSvgHeight)
              : maxSvgHeight;
          final svgHeight = rawFit < 24.0 ? 0.0 : rawFit;

          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: cardConstraints.maxWidth.isFinite
                    ? cardConstraints.maxWidth - (isCompact ? 24 : 36)
                    : 480,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.royalPlum,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 12,
                          color: AppColors.champagneGold,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            slide.badgeLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.pureWhite,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (svgHeight > 0) ...[
                    SizedBox(height: gapHeight),
                    SvgPicture.asset(
                      slide.imageAsset,
                      height: svgHeight,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlideDetails(
    IntroSlide slide, {
    required bool isCompact,
    required bool centered,
  }) {
    final align = centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : TextAlign.start;

    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          slide.title,
          textAlign: textAlign,
          style: TextStyle(
            color: AppColors.darkPlum,
            fontSize: isCompact ? 20 : 24,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: isCompact ? 5 : 8),
        Text(
          slide.description,
          textAlign: textAlign,
          style: TextStyle(
            color: AppColors.mutedGrey,
            fontSize: isCompact ? 12 : 13.5,
            height: 1.38,
          ),
        ),
        SizedBox(height: isCompact ? 8 : 12),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isCompact ? 9 : 12),
          decoration: AppDecorations.card(radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < slide.highlights.length; i++) ...[
                _HighlightRow(
                  highlight: slide.highlights[i],
                  isCompact: isCompact,
                ),
                if (i < slide.highlights.length - 1)
                  SizedBox(height: isCompact ? 5 : 8),
              ],
            ],
          ),
        ),
        SizedBox(height: isCompact ? 7 : 10),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: isCompact ? 7 : 9,
          ),
          decoration: BoxDecoration(
            color: AppColors.champagneGold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.champagneGold.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            mainAxisAlignment:
                centered ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              const Icon(
                Icons.format_quote_rounded,
                size: 16,
                color: AppColors.royalPlum,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  slide.mainMessage,
                  textAlign: centered ? TextAlign.center : TextAlign.start,
                  style: TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: isCompact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomControls({
    required bool isCompact,
    required bool isShortViewport,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Obx(
          () => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              IntroController.slides.length,
              (index) {
                final isActive = controller.currentPage.value == index;
                return GestureDetector(
                  onTap: () => controller.goToPage(index),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: isActive ? 24 : 9,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.royalPlum
                            : AppColors.warmBeige,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        SizedBox(height: isShortViewport ? 8 : (isCompact ? 10 : 12)),
        Obx(
          () => ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              width: double.infinity,
              height: isShortViewport ? 48 : 52,
              child: ElevatedButton(
                onPressed: controller.onPrimaryPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalPlum,
                  foregroundColor: AppColors.pureWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      controller.isLastPage ? 'Get Started' : 'Next',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      controller.isLastPage
                          ? Icons.rocket_launch_rounded
                          : Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.champagneGold,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({
    required this.highlight,
    this.isCompact = false,
  });

  final IntroHighlight highlight;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: isCompact ? 26 : 28,
          height: isCompact ? 26 : 28,
          decoration: BoxDecoration(
            color: AppColors.paleLavender.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            highlight.icon,
            size: isCompact ? 14 : 15,
            color: AppColors.royalPlum,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            highlight.label,
            style: TextStyle(
              color: AppColors.darkPlum,
              fontSize: isCompact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              height: 1.28,
            ),
          ),
        ),
      ],
    );
  }
}
