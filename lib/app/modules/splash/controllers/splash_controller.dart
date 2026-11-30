import 'package:get/get.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class SplashController extends GetxController {
  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();

  @override
  void onReady() {
    super.onReady();
    _resolveInitialRoute();
  }

  Future<void> _resolveInitialRoute() async {
    var user = _authRepository.currentUser;
    if (user == null) {
      final hasSeenIntro =
          Get.isRegistered<LocalStorageService>() &&
          Get.find<LocalStorageService>().hasSeenIntro;
      Get.offAllNamed(hasSeenIntro ? AppRoutes.login : AppRoutes.intro);
      return;
    }

    try {
      user = await _authRepository.reloadCurrentUser();
    } catch (_) {
      // Keep cached FirebaseAuth user if offline.
    }

    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    final usesPasswordProvider = user.providerData.any(
      (info) => info.providerId == 'password',
    );
    if (usesPasswordProvider && !user.emailVerified) {
      Get.offAllNamed(AppRoutes.emailVerification);
      return;
    }

    try {
      final profile = await _userRepository.getUser(user.uid);
      if (profile == null) {
        await _authRepository.logout();
        Get.offAllNamed(AppRoutes.login);
        return;
      }

      if (Get.isRegistered<LocalStorageService>()) {
        await Get.find<LocalStorageService>().setOnboardingCompleted(
          user.uid,
          profile.isOnboardingCompleted,
        );
      }

      Get.offAllNamed(
        profile.isOnboardingCompleted
            ? AppRoutes.dashboard
            : AppRoutes.onboarding,
      );
    } catch (_) {
      final localDone =
          Get.isRegistered<LocalStorageService>() &&
          Get.find<LocalStorageService>().isOnboardingCompleted(user.uid);
      Get.offAllNamed(localDone ? AppRoutes.dashboard : AppRoutes.onboarding);
    }
  }
}
