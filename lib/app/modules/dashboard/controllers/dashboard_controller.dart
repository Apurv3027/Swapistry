import 'dart:async';

import 'package:get/get.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/push_notification_service.dart';
import '../../../routes/app_routes.dart';

class DashboardController extends GetxController {
  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();

  final isLoading = true.obs;
  final currentTab = 0.obs; // 0 = Explore, 1 = Matches, 2 = Chat, 3 = Profile
  final userProfile = Rxn<UserModel>();

  void setTab(int index) {
    currentTab.value = index.clamp(0, 3);
  }

  StreamSubscription<UserModel?>? _profileSubscription;

  @override
  void onInit() {
    super.onInit();
    _subscribeToProfile();
  }

  @override
  void onClose() {
    _profileSubscription?.cancel();
    super.onClose();
  }

  void _subscribeToProfile() {
    final user = _authRepository.currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    if (Get.isRegistered<PushNotificationService>()) {
      Get.find<PushNotificationService>().bindUser(user.uid);
    }

    isLoading.value = true;
    _profileSubscription?.cancel();
    _profileSubscription = _userRepository.watchUser(user.uid).listen(
      (profile) {
        userProfile.value = profile;
        isLoading.value = false;
      },
      onError: (_) {
        isLoading.value = false;
        if (userProfile.value == null) {
          AppSnackbar.error('Error', 'Unable to load profile.');
        }
      },
    );
  }

  Future<void> loadProfile() async {
    final user = _authRepository.currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    try {
      if (userProfile.value == null) {
        if (Get.isRegistered<PushNotificationService>()) {
      Get.find<PushNotificationService>().bindUser(user.uid);
    }

    isLoading.value = true;
      }
      userProfile.value = await _userRepository.getUser(user.uid);
      if (_profileSubscription == null) {
        _subscribeToProfile();
      }
    } catch (_) {
      AppSnackbar.error('Error', 'Unable to load profile.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _profileSubscription?.cancel();
    if (Get.isRegistered<PushNotificationService>()) {
      await Get.find<PushNotificationService>().unbindUser();
    }
    await _authRepository.logout();
    Get.offAllNamed(AppRoutes.login);
  }
}
