import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/cloudinary_service.dart';
import '../../../data/services/local_storage_service.dart';
import '../../../routes/app_routes.dart';

class OnboardingController extends GetxController {
  final AuthRepository _authRepository = Get.find<AuthRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();
  final CloudinaryService _cloudinaryService = Get.find<CloudinaryService>();

  final ImagePicker _imagePicker = ImagePicker();

  final currentStep = 0.obs;
  final isLoading = false.obs;
  final isUploadingImage = false.obs;
  final isEditMode = false.obs;

  final selectedImagePath = ''.obs;
  final profileImageUrl = ''.obs;
  final profileImagePublicId = ''.obs;
  final userFullName = ''.obs;

  final fullNameController = TextEditingController();
  final bioController = TextEditingController();
  final cityController = TextEditingController();
  final countryController = TextEditingController();
  final customTeachingSkillController = TextEditingController();
  final customLearningSkillController = TextEditingController();

  final selectedTeachingLevel = 'Intermediate'.obs;
  final selectedLearningLevel = 'Beginner'.obs;

  final teachingSkills = <Map<String, dynamic>>[].obs;
  final learningSkills = <Map<String, dynamic>>[].obs;
  final selectedRoles = <String>[UserRoles.teacher, UserRoles.learner].obs;

  bool get isTeacherSelected => selectedRoles.contains(UserRoles.teacher);
  bool get isLearnerSelected => selectedRoles.contains(UserRoles.learner);

  List<String> get stepKeys => [
    'profile',
    if (isTeacherSelected) 'teach',
    if (isLearnerSelected) 'learn',
  ];

  String get currentStepKey {
    final keys = stepKeys;
    final index = currentStep.value.clamp(0, keys.length - 1);
    return keys[index];
  }

  bool get isLastStep => currentStep.value >= stepKeys.length - 1;

  void toggleRole(String role) {
    if (!isEditMode.value) return;
    if (!UserRoles.validRoles.contains(role)) return;
    if (selectedRoles.contains(role)) {
      if (selectedRoles.length == 1) {
        _showError('Select at least one role to continue.');
        return;
      }
      selectedRoles.remove(role);
    } else {
      selectedRoles.add(role);
    }
  }

  static const List<String> suggestedSkills = [
    'Flutter',
    'Dart',
    'UI/UX Design',
    'Python',
    'JavaScript',
    'Graphic Design',
    'Photography',
    'Video Editing',
    'Guitar',
    'Public Speaking',
    'Digital Marketing',
    'Data Analysis',
  ];

  static const List<String> skillLevels = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['isEdit'] == true) {
      isEditMode.value = true;
    }
    _loadExistingProfile();
  }

  @override
  void onClose() {
    fullNameController.dispose();
    bioController.dispose();
    cityController.dispose();
    countryController.dispose();
    customTeachingSkillController.dispose();
    customLearningSkillController.dispose();
    super.onClose();
  }

  Future<void> _loadExistingProfile() async {
    final user = _authRepository.currentUser;
    if (user == null) return;

    try {
      final profile = await _userRepository.getUser(user.uid);
      if (profile == null) return;

      userFullName.value = profile.fullName;
      if (profile.fullName.isNotEmpty) {
        fullNameController.text = profile.fullName;
      }
      profileImageUrl.value = profile.profileImageUrl;
      profileImagePublicId.value = profile.profileImagePublicId;

      if (profile.bio.isNotEmpty) {
        bioController.text = profile.bio;
      }
      if ((profile.location['city'] as String?)?.isNotEmpty ?? false) {
        cityController.text = profile.location['city'] as String;
      }
      if ((profile.location['country'] as String?)?.isNotEmpty ?? false) {
        countryController.text = profile.location['country'] as String;
      }
      if (profile.teachingSkills.isNotEmpty) {
        teachingSkills.assignAll(profile.teachingSkills);
      }
      if (profile.learningSkills.isNotEmpty) {
        learningSkills.assignAll(profile.learningSkills);
      }
      if (profile.isOnboardingCompleted) {
        isEditMode.value = true;
      }
      if (profile.roles.isNotEmpty) {
        selectedRoles.assignAll(
          profile.isOnboardingCompleted
              ? profile.roles
              : UserRoles.defaultRoles,
        );
      }
    } catch (_) {
      // Non-fatal: user can still complete onboarding fresh.
    }
  }

  Future<void> pickAndUploadProfileImage(ImageSource source) async {
    final user = _authRepository.currentUser;
    if (user == null) return;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      selectedImagePath.value = pickedFile.path;
      isUploadingImage.value = true;

      final result = await _cloudinaryService.uploadProfileImage(
        filePath: pickedFile.path,
        userId: user.uid,
      );

      profileImageUrl.value = result.secureUrl;
      profileImagePublicId.value = result.publicId;

      await _userRepository.updateUser(user.uid, {
        'profileImageUrl': result.secureUrl,
        'profileImagePublicId': result.publicId,
      });

      Get.snackbar(
        'Uploaded',
        'Profile picture saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Upload Failed',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isUploadingImage.value = false;
    }
  }

  bool isTeachingSkillSelected(String name) =>
      teachingSkills.any((s) => s['name'] == name);

  bool isLearningSkillSelected(String name) =>
      learningSkills.any((s) => s['name'] == name);

  void toggleTeachingSkill(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final existingIndex = teachingSkills.indexWhere(
      (s) => (s['name'] as String).toLowerCase() == trimmed.toLowerCase(),
    );

    if (existingIndex >= 0) {
      teachingSkills.removeAt(existingIndex);
    } else {
      teachingSkills.add({
        'name': trimmed,
        'level': selectedTeachingLevel.value,
      });
    }
  }

  void addCustomTeachingSkill() {
    final name = customTeachingSkillController.text.trim();
    if (name.isEmpty) return;

    final exists = teachingSkills.any(
      (s) => (s['name'] as String).toLowerCase() == name.toLowerCase(),
    );
    if (!exists) {
      teachingSkills.add({
        'name': name,
        'level': selectedTeachingLevel.value,
      });
    }
    customTeachingSkillController.clear();
  }

  void toggleLearningSkill(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final existingIndex = learningSkills.indexWhere(
      (s) => (s['name'] as String).toLowerCase() == trimmed.toLowerCase(),
    );

    if (existingIndex >= 0) {
      learningSkills.removeAt(existingIndex);
    } else {
      learningSkills.add({
        'name': trimmed,
        'level': selectedLearningLevel.value,
      });
    }
  }

  void addCustomLearningSkill() {
    final name = customLearningSkillController.text.trim();
    if (name.isEmpty) return;

    final exists = learningSkills.any(
      (s) => (s['name'] as String).toLowerCase() == name.toLowerCase(),
    );
    if (!exists) {
      learningSkills.add({
        'name': name,
        'level': selectedLearningLevel.value,
      });
    }
    customLearningSkillController.clear();
  }

  void nextStep() {
    final key = currentStepKey;

    if (key == 'profile') {
      if (isUploadingImage.value) {
        _showError('Please wait for your profile image upload to finish.');
        return;
      }
      if (selectedRoles.isEmpty) {
        _showError('Please select at least one role.');
        return;
      }
      if (cityController.text.trim().isEmpty ||
          countryController.text.trim().isEmpty) {
        _showError('Please enter your city and country.');
        return;
      }
      if (!isLastStep) {
        currentStep.value++;
        return;
      }
    }

    if (key == 'teach') {
      if (teachingSkills.isEmpty) {
        _showError('Please select at least one skill you can teach.');
        return;
      }
      if (!isLastStep) {
        currentStep.value++;
        return;
      }
    }

    if (key == 'learn' && learningSkills.isEmpty) {
      _showError('Please select at least one skill you want to learn.');
      return;
    }

    completeOnboarding();
  }

  void previousStep() {
    if (currentStep.value > 0) {
      currentStep.value--;
    }
  }

  Future<void> completeOnboarding() async {
    if (isTeacherSelected && teachingSkills.isEmpty) {
      _showError('Please select at least one skill you can teach.');
      return;
    }
    if (isLearnerSelected && learningSkills.isEmpty) {
      _showError('Please select at least one skill you want to learn.');
      return;
    }

    final user = _authRepository.currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    try {
      isLoading.value = true;

      final roles = selectedRoles.toList();
      final activeRole = UserRoles.normalizeActiveRole(null, roles);

      await _userRepository.updateOnboarding(
        user.uid,
        teachingSkills: isTeacherSelected ? teachingSkills.toList() : const [],
        learningSkills: isLearnerSelected ? learningSkills.toList() : const [],
        location: {
          'city': cityController.text.trim(),
          'country': countryController.text.trim(),
        },
        roles: roles,
        activeRole: activeRole,
        fullName: fullNameController.text.trim(),
        bio: bioController.text.trim(),
        profileImageUrl: profileImageUrl.value,
        profileImagePublicId: profileImagePublicId.value,
      );

      if (Get.isRegistered<LocalStorageService>()) {
        await Get.find<LocalStorageService>().setOnboardingCompleted(
          user.uid,
          true,
        );
      }

      Get.offAllNamed(AppRoutes.dashboard);
    } catch (e) {
      _showError('Could not complete onboarding. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    Get.offAllNamed(AppRoutes.login);
  }

  void _showError(String message) {
    Get.snackbar('Required', message, snackPosition: SnackPosition.BOTTOM);
  }
}
