import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class IntroHighlight {
  const IntroHighlight({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

class IntroSlide {
  const IntroSlide({
    required this.badgeLabel,
    required this.title,
    required this.description,
    required this.mainMessage,
    required this.imageAsset,
    required this.highlights,
  });

  final String badgeLabel;
  final String title;
  final String description;
  final String mainMessage;
  final String imageAsset;
  final List<IntroHighlight> highlights;
}

class IntroController extends GetxController {
  final PageController pageController = PageController();
  final currentPage = 0.obs;

  static const List<IntroSlide> slides = [
    IntroSlide(
      badgeLabel: 'SHARE YOUR CRAFT',
      title: 'Everyone Has Something to Teach',
      description:
          'Turn your skills into meaningful exchanges and mentor learners worldwide.',
      mainMessage: 'Your knowledge has value. Share it with the world.',
      imageAsset: 'assets/images/intro_slide_1.svg',
      highlights: [
        IntroHighlight(
          icon: Icons.school_outlined,
          label: 'Offer coding, design, music, languages & 50+ skills',
        ),
        IntroHighlight(
          icon: Icons.videocam_outlined,
          label: 'Host Google Meet sessions or local meetups',
        ),
        IntroHighlight(
          icon: Icons.verified_outlined,
          label: 'Build verified teaching hours & partner ratings',
        ),
      ],
    ),
    IntroSlide(
      badgeLabel: 'SMART ROLE MATCHING',
      title: 'Find Your Perfect Learning Match',
      description:
          'Discover partners who teach what you want to learn and need what you know.',
      mainMessage: 'The right connection can unlock new possibilities.',
      imageAsset: 'assets/images/intro_slide_2.svg',
      highlights: [
        IntroHighlight(
          icon: Icons.auto_awesome_rounded,
          label: '2-way reciprocal swaps or 1-way mentorships',
        ),
        IntroHighlight(
          icon: Icons.near_me_outlined,
          label: 'Match by skill level, availability & city proximity',
        ),
        IntroHighlight(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Real-time chat to align goals before confirming',
        ),
      ],
    ),
    IntroSlide(
      badgeLabel: 'FAIR CREDIT ECONOMY',
      title: 'Learn More. Grow Together.',
      description:
          'Earn SkillSwap credits when you teach and spend them to learn—no fees required.',
      mainMessage: 'Every skill you share brings you one step forward.',
      imageAsset: 'assets/images/intro_slide_3.svg',
      highlights: [
        IntroHighlight(
          icon: Icons.toll_rounded,
          label: 'Start with 100 free Welcome Credits on signup',
        ),
        IntroHighlight(
          icon: Icons.calendar_month_rounded,
          label: 'Calendar booking, conflict checks & reminders',
        ),
        IntroHighlight(
          icon: Icons.handshake_outlined,
          label: 'Dual-confirmed sessions for trusted exchanges',
        ),
      ],
    ),
  ];

  bool get isLastPage => currentPage.value == slides.length - 1;

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  Future<void> goToPage(int index) async {
    if (index < 0 || index >= slides.length) return;
    await pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> onPrimaryPressed() async {
    if (!isLastPage) {
      await pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    await finishIntro();
  }

  Future<void> finishIntro() async {
    if (Get.isRegistered<LocalStorageService>()) {
      await Get.find<LocalStorageService>().setHasSeenIntro(true);
    }
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
