import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/skill_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/skill_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

class SkillsController extends GetxController {
  SkillsController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final SkillRepository _skillRepository;

  final isLoading = true.obs;
  final isSaving = false.obs;
  final activeTab = 0.obs; // 0 = Teaching, 1 = Learning
  final selectedCategoryFilter = 'All'.obs;
  final searchQuery = ''.obs;
  final searchController = TextEditingController();

  final userProfile = Rxn<UserModel>();
  final teachingSkills = <SkillModel>[].obs;
  final learningSkills = <SkillModel>[].obs;
  final categories = <SkillCategoryInfo>[...SkillCatalog.categories].obs;
  final catalogItems = <CatalogSkillItem>[...SkillCatalog.items].obs;
  final communitySuggestions = <SkillSuggestionModel>[].obs;

  StreamSubscription<UserModel?>? _profileSubscription;
  StreamSubscription<List<SkillCategoryInfo>>? _categoriesSubscription;
  StreamSubscription<List<CatalogSkillItem>>? _catalogSubscription;
  StreamSubscription<List<SkillSuggestionModel>>? _suggestionsSubscription;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['initialTab'] is int) {
      activeTab.value = (args['initialTab'] as int).clamp(0, 1);
    }
    if (!autoLoad) {
      isLoading.value = false;
      return;
    }
    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _skillRepository = Get.find<SkillRepository>();
    _seedFromDashboardIfAvailable();
    _subscribeToUserSkills();
    _subscribeToDynamicCatalog();
  }

  @override
  void onClose() {
    _profileSubscription?.cancel();
    _categoriesSubscription?.cancel();
    _catalogSubscription?.cancel();
    _suggestionsSubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }

  bool get isTeachingTab => activeTab.value == 0;

  List<String> get availableCategoryNames {
    final names = categories.map((c) => c.name).toList();
    if (!names.any((name) => name.toLowerCase() == 'other')) {
      names.add('Other');
    }
    return names;
  }

  void setActiveTab(int index) {
    activeTab.value = index.clamp(0, 1);
  }

  void setCategoryFilter(String category) {
    selectedCategoryFilter.value = category;
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  void clearFilters() {
    selectedCategoryFilter.value = 'All';
    searchQuery.value = '';
    searchController.clear();
  }

  void _seedFromDashboardIfAvailable() {
    if (!Get.isRegistered<DashboardController>()) return;
    final cachedProfile = Get.find<DashboardController>().userProfile.value;
    if (cachedProfile == null) return;

    userProfile.value = cachedProfile;
    teachingSkills.assignAll(cachedProfile.teachingSkillModels);
    learningSkills.assignAll(cachedProfile.learningSkillModels);
    isLoading.value = false;
  }

  List<SkillModel> filteredSkills(bool isTeaching) {
    final source = isTeaching ? teachingSkills : learningSkills;
    final category = selectedCategoryFilter.value.trim().toLowerCase();
    final query = searchQuery.value.trim().toLowerCase();

    return source.where((skill) {
      if (category != 'all' && skill.category.toLowerCase() != category) {
        return false;
      }
      if (query.isEmpty) return true;
      return skill.name.toLowerCase().contains(query) ||
          skill.category.toLowerCase().contains(query) ||
          skill.description.toLowerCase().contains(query);
    }).toList();
  }

  void _subscribeToUserSkills() {
    final user = _authRepository.currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    if (userProfile.value == null) {
      isLoading.value = true;
    }
    _profileSubscription?.cancel();
    _profileSubscription = _userRepository.watchUser(user.uid).listen(
      (profile) {
        userProfile.value = profile;
        if (profile != null) {
          teachingSkills.assignAll(profile.teachingSkillModels);
          learningSkills.assignAll(profile.learningSkillModels);
        }
        isLoading.value = false;
      },
      onError: (_) {
        isLoading.value = false;
        if (userProfile.value == null) {
          AppSnackbar.error('Error', 'Unable to load your skills.');
        }
      },
    );
  }

  void _subscribeToDynamicCatalog() {
    _categoriesSubscription?.cancel();
    _categoriesSubscription = _skillRepository.watchCategories().listen(
      (items) {
        if (items.isNotEmpty) {
          categories.assignAll(items);
        }
      },
      onError: (_) {},
    );

    _catalogSubscription?.cancel();
    _catalogSubscription = _skillRepository.watchCatalogSkills().listen(
      (items) {
        if (items.isNotEmpty) {
          catalogItems.assignAll(items);
        }
      },
      onError: (_) {},
    );

    _suggestionsSubscription?.cancel();
    _suggestionsSubscription =
        _skillRepository.watchCommunitySuggestions().listen(
      (items) {
        communitySuggestions.assignAll(items);
      },
      onError: (_) {},
    );
  }

  Future<bool> saveSkill(
    SkillModel skill, {
    required bool isTeaching,
    bool isEditing = false,
  }) async {
    final user = _authRepository.currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return false;
    }

    final targetList = isTeaching ? teachingSkills : learningSkills;
    final normalizedName = skill.name.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      AppSnackbar.warning('Required', 'Please enter a skill name.');
      return false;
    }

    final duplicateExists = targetList.any((existing) {
      if (isEditing && existing.id == skill.id) return false;
      return existing.name.trim().toLowerCase() == normalizedName;
    });

    if (duplicateExists) {
      AppSnackbar.warning(
        'Already Added',
        '${skill.name.trim()} is already in your ${isTeaching ? 'teaching' : 'learning'} list.',
      );
      return false;
    }

    final previous = List<SkillModel>.from(targetList);
    final updated = List<SkillModel>.from(targetList);
    if (isEditing) {
      final index = updated.indexWhere((item) => item.id == skill.id);
      if (index >= 0) {
        updated[index] = skill;
      } else {
        updated.add(skill);
      }
    } else {
      updated.add(skill);
    }

    targetList.assignAll(updated);

    try {
      isSaving.value = true;
      final persistedList = await _skillRepository.upsertUserSkill(
        user.uid,
        skill: skill,
        isTeaching: isTeaching,
        isEditing: isEditing,
      );
      targetList.assignAll(persistedList);
      AppSnackbar.success(
        isEditing ? 'Skill Updated' : 'Skill Added',
        '${skill.name.trim()} saved to your profile.',
      );
      return true;
    } catch (_) {
      targetList.assignAll(previous);
      AppSnackbar.error(
        'Save Failed',
        'Could not save ${skill.name.trim()}. Please try again.',
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteSkill(
    SkillModel skill, {
    required bool isTeaching,
  }) async {
    final user = _authRepository.currentUser;
    if (user == null) return;

    final targetList = isTeaching ? teachingSkills : learningSkills;
    final previous = List<SkillModel>.from(targetList);
    final updated = targetList
        .where((item) => item.id != skill.id && item.name != skill.name)
        .toList();

    targetList.assignAll(updated);

    try {
      isSaving.value = true;
      final persistedList = await _skillRepository.deleteUserSkill(
        user.uid,
        skill: skill,
        isTeaching: isTeaching,
      );
      targetList.assignAll(persistedList);
      AppSnackbar.success('Skill Removed', '${skill.name} has been removed.');
    } catch (_) {
      targetList.assignAll(previous);
      AppSnackbar.error(
        'Remove Failed',
        'Could not remove ${skill.name}. Please try again.',
      );
    } finally {
      isSaving.value = false;
    }
  }

  Future<SkillSuggestionModel?> suggestNewSkill({
    required String name,
    required String category,
    String description = '',
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      AppSnackbar.warning('Required', 'Please enter a skill name.');
      return null;
    }

    final uid = _authRepository.currentUser?.uid ?? 'anonymous';
    final suggestion = SkillSuggestionModel(
      name: trimmedName,
      category: category.trim().isEmpty ? 'Other' : category.trim(),
      suggestedByUid: uid,
      description: description.trim(),
    );

    final persistedRemotely =
        await _skillRepository.submitSkillSuggestion(suggestion);

    final alreadyInList = communitySuggestions.any(
      (item) => item.name.toLowerCase() == trimmedName.toLowerCase(),
    );
    if (!alreadyInList) {
      communitySuggestions.insert(0, suggestion);
    }

    AppSnackbar.success(
      'Skill Suggested',
      persistedRemotely
          ? '"$trimmedName" was submitted to the catalog and is ready to add.'
          : '"$trimmedName" is ready to add to your profile.',
    );
    return suggestion;
  }
}
