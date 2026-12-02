import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/skill_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../models/explore_models.dart';

class ExploreController extends GetxController {
  ExploreController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final SkillRepository _skillRepository;

  static const List<String> quickSearchExamples = [
    'Flutter developers near me',
    'UI/UX designers',
    'People teaching Python',
    'Guitar lessons',
    'Photography mentors',
  ];

  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final searchQuery = ''.obs;
  final searchController = TextEditingController();
  final filters = const ExploreFilterState().obs;
  final sortOption = ExploreSortOption.bestMatch.obs;

  final currentUser = Rxn<UserModel>();
  final allUsers = <UserModel>[].obs;
  final categories = <SkillCategoryInfo>[...SkillCatalog.categories].obs;

  StreamSubscription<UserModel?>? _currentUserSubscription;
  StreamSubscription<List<UserModel>>? _usersSubscription;
  StreamSubscription<List<SkillCategoryInfo>>? _categoriesSubscription;

  @override
  void onInit() {
    super.onInit();
    if (!autoLoad) {
      isLoading.value = false;
      return;
    }
    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _skillRepository = Get.isRegistered<SkillRepository>()
        ? Get.find<SkillRepository>()
        : Get.put<SkillRepository>(SkillRepository(), permanent: false);

    _seedCurrentUserFromDashboard();
    _subscribeToData();
  }

  @override
  void onClose() {
    _currentUserSubscription?.cancel();
    _usersSubscription?.cancel();
    _categoriesSubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }

  List<ExploreCandidate> get results {
    return ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: currentUser.value,
      query: searchQuery.value,
      filters: filters.value,
      sort: sortOption.value,
    );
  }

  void _seedCurrentUserFromDashboard() {
    if (!Get.isRegistered<DashboardController>()) return;
    final profile = Get.find<DashboardController>().userProfile.value;
    if (profile != null) {
      currentUser.value = profile;
    }
  }

  void _subscribeToData() {
    final authUser = _authRepository.currentUser;
    if (authUser != null) {
      _currentUserSubscription?.cancel();
      _currentUserSubscription = _userRepository.watchUser(authUser.uid).listen(
        (user) {
          currentUser.value = user;
        },
        onError: (_) {},
      );
    }

    isLoading.value = true;
    errorMessage.value = '';
    _usersSubscription?.cancel();
    _usersSubscription = _userRepository.watchDiscoverableUsers().listen(
      (users) {
        allUsers.assignAll(users);
        errorMessage.value = '';
        isLoading.value = false;
      },
      onError: (Object error) {
        isLoading.value = false;
        final text = error.toString().toLowerCase();
        if (text.contains('permission-denied') ||
            text.contains('permission_denied')) {
          errorMessage.value =
              'Firestore security rules do not allow reading peer profiles yet. Publish the updated firestore.rules and tap Retry.';
        } else {
          errorMessage.value = 'Unable to load skill partners right now.';
        }
      },
    );

    _categoriesSubscription?.cancel();
    _categoriesSubscription = _skillRepository.watchCategories().listen(
      (items) {
        if (items.isNotEmpty) {
          categories.assignAll(items);
        }
      },
      onError: (_) {},
    );
  }

  Future<void> refreshDiscovery() async {
    try {
      errorMessage.value = '';
      final users = await _userRepository.fetchDiscoverableUsers();
      allUsers.assignAll(users);
      if (_usersSubscription == null) {
        _subscribeToData();
      }
    } catch (error) {
      final text = error.toString().toLowerCase();
      if (text.contains('permission-denied') ||
          text.contains('permission_denied')) {
        errorMessage.value =
            'Firestore security rules do not allow reading peer profiles yet. Publish the updated firestore.rules and tap Retry.';
      } else {
        AppSnackbar.error('Refresh Failed', 'Could not refresh skill partners.');
      }
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void applyExampleSearch(String example) {
    searchController.text = example;
    searchController.selection = TextSelection.collapsed(offset: example.length);
    searchQuery.value = example;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void updateFilters(ExploreFilterState next) {
    filters.value = next;
  }

  void setCategory(String category) {
    if (category == 'All' || filters.value.category == category) {
      filters.value = filters.value.copyWith(clearCategory: true);
    } else {
      filters.value = filters.value.copyWith(category: category);
    }
  }

  void setSortOption(ExploreSortOption option) {
    sortOption.value = option;
  }

  void clearAllFilters() {
    filters.value = const ExploreFilterState();
    clearSearch();
  }
}
