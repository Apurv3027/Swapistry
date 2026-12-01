import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class SplashController extends GetxController {
  static const Duration _minSplashDuration = Duration(milliseconds: 1600);

  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();

  @override
  void onReady() {
    super.onReady();
    _resolveInitialRoute();
  }

  Future<void> _resolveInitialRoute() async {
    final minDelay = Future<void>.delayed(_minSplashDuration);
    final targetRoute = await _determineTargetRoute();
    await minDelay;
    if (isClosed) return;
    Get.offAllNamed(targetRoute);
  }

  Future<String> _determineTargetRoute() async {
    var user = _authRepository.currentUser;
    if (user == null) {
      final hasSeenIntro =
          Get.isRegistered<LocalStorageService>() &&
          Get.find<LocalStorageService>().hasSeenIntro;
      return hasSeenIntro ? AppRoutes.login : AppRoutes.intro;
    }

    try {
      user = await _authRepository.reloadCurrentUser();
    } catch (_) {
      // Keep cached FirebaseAuth user if offline.
    }

    if (user == null) {
      return AppRoutes.login;
    }

    final usesPasswordProvider = user.providerData.any(
      (info) => info.providerId == 'password',
    );
    if (usesPasswordProvider && !user.emailVerified) {
      return AppRoutes.emailVerification;
    }

    try {
      final profile = await _userRepository.getUser(user.uid);
      if (profile == null) {
        await _authRepository.logout();
        return AppRoutes.login;
      }

      if (Get.isRegistered<LocalStorageService>()) {
        await Get.find<LocalStorageService>().setOnboardingCompleted(
          user.uid,
          profile.isOnboardingCompleted,
        );
      }

      return profile.isOnboardingCompleted
          ? AppRoutes.dashboard
          : AppRoutes.onboarding;
    } catch (_) {
      final localDone =
          Get.isRegistered<LocalStorageService>() &&
          Get.find<LocalStorageService>().isOnboardingCompleted(user.uid);
      return localDone ? AppRoutes.dashboard : AppRoutes.onboarding;
    }
  }
}
