import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class IntroSlide {
  const IntroSlide({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
}

class IntroController extends GetxController {
  final PageController pageController = PageController();
  final currentPage = 0.obs;

  static const List<IntroSlide> slides = [
    IntroSlide(
      title: 'Welcome,\nExplorer!',
      subtitle: 'Exchange your skills and expand\nyour horizons effortlessly.',
      imageAsset: 'assets/images/intro_slide_1.svg',
    ),
    IntroSlide(
      title: 'Teach What\nYou Know',
      subtitle: 'Share your expertise with learners\nand earn skill credits.',
      imageAsset: 'assets/images/intro_slide_2.svg',
    ),
    IntroSlide(
      title: 'Learn New\nSkills Daily',
      subtitle: 'Connect with talented peers nearby\nand grow together.',
      imageAsset: 'assets/images/intro_slide_3.svg',
    ),
  ];

  bool get isLastPage => currentPage.value == slides.length - 1;

  void onPageChanged(int index) {
    currentPage.value = index;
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
