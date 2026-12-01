import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class IntroSlide {
  const IntroSlide({
    required this.title,
    required this.description,
    required this.mainMessage,
    required this.imageAsset,
  });

  final String title;
  final String description;
  final String mainMessage;
  final String imageAsset;
}

class IntroController extends GetxController {
  final PageController pageController = PageController();
  final currentPage = 0.obs;

  static const List<IntroSlide> slides = [
    IntroSlide(
      title: 'Everyone Has Something to Teach',
      description:
          'Share your knowledge, showcase your skills and help others discover what they\'re capable of. Your experience could be someone\'s next big opportunity.',
      mainMessage: 'Your knowledge has value. Share it with the world.',
      imageAsset: 'assets/images/intro_slide_1.svg',
    ),
    IntroSlide(
      title: 'Find Your Perfect Learning Match',
      description:
          'Connect with people who have the skills you want to learn and discover others who want to learn from you. Make meaningful connections through shared interests.',
      mainMessage: 'The right connection can unlock new possibilities.',
      imageAsset: 'assets/images/intro_slide_2.svg',
    ),
    IntroSlide(
      title: 'Learn More. Grow Together.',
      description:
          'Teach what you know, learn what inspires you and earn SkillSwap credits along the way. Build new abilities and grow together without traditional monetary payments.',
      mainMessage: 'Every skill you share brings you one step forward.',
      imageAsset: 'assets/images/intro_slide_3.svg',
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
