import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/responsive_layout.dart';
import '../controllers/explore_controller.dart';
import '../models/explore_models.dart';
import '../widgets/explore_filter_sheet.dart';
import '../widgets/explore_mentor_card.dart';
import '../widgets/explore_mentor_detail_sheet.dart';

class ExploreView extends GetView<ExploreController> {
  const ExploreView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  Future<void> _openFilterSheet(BuildContext context) async {
    final result = await showExploreFilterSheet(
      context,
      initialFilters: controller.filters.value,
      initialSort: controller.sortOption.value,
      categories: controller.categories.toList(),
    );
    if (result == null) return;

    controller.updateFilters(result.filters);
    controller.setSortOption(result.sortOption);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;

    final bodyContent = AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Column(
        children: [
          _buildHeader(context, horizontalPad: horizontalPad, isCompact: isCompact),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.royalPlum),
                );
              }

              final candidates = controller.results;
              final activeFilters = controller.filters.value;
              final activeSort = controller.sortOption.value;

              return RefreshIndicator(
                onRefresh: controller.refreshDiscovery,
                color: AppColors.royalPlum,
                backgroundColor: AppColors.pureWhite,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    16,
                    horizontalPad,
                    24,
                  ),
                  child: ResponsiveCenter(
                    maxWidth: ResponsiveBreakpoints.contentMaxWidth(
                      screenWidth,
                      phoneMax: 620,
                      tabletMax: 860,
                      desktopMax: 1080,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchAndControls(
                          context,
                          activeFilters: activeFilters,
                          activeSort: activeSort,
                        ),
                        const SizedBox(height: 12),
                        _buildQuickSearchChips(),
                        const SizedBox(height: 14),
                        _buildCategoryStrip(activeFilters),
                        const SizedBox(height: 14),
                        _buildResultsHeader(
                          count: candidates.length,
                          activeFilters: activeFilters,
                          activeSort: activeSort,
                        ),
                        const SizedBox(height: 12),
                        if (controller.errorMessage.value.isNotEmpty &&
                            candidates.isEmpty)
                          _buildErrorState(controller.errorMessage.value)
                        else if (candidates.isEmpty)
                          _buildEmptyState(activeFilters)
                        else
                          ResponsiveCardGrid(
                            children: candidates
                                .map(
                                  (candidate) => ExploreMentorCard(
                                    candidate: candidate,
                                    onTap: () => showExploreMentorDetailSheet(
                                      context,
                                      candidate: candidate,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );

    if (embedded) {
      return ColoredBox(
        color: AppColors.scaffoldBackground,
        child: bodyContent,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: bodyContent,
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required double horizontalPad,
    required bool isCompact,
  }) {
    return Container(
      color: AppColors.royalPlum,
      child: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: ResponsiveBreakpoints.contentMaxWidth(
            MediaQuery.sizeOf(context).width,
            phoneMax: 620,
            tabletMax: 860,
            desktopMax: 1080,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              10,
              horizontalPad,
              14,
            ),
            child: Obx(() {
              final me = controller.currentUser.value;
              final locationText = me?.locationDisplay ?? '';

              return Row(
                children: [
                  if (!embedded && Navigator.of(context).canPop()) ...[
                    IconButton(
                      onPressed: () => Get.back<void>(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.pureWhite,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Explore Skills',
                          style: TextStyle(
                            color: AppColors.pureWhite,
                            fontSize: isCompact ? 20 : 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13.5,
                              color: AppColors.champagneGold,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                locationText.isNotEmpty
                                    ? locationText
                                    : 'Set your city to find peers nearby',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.paleLavender,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Manage My Skills',
                    onPressed: () => Get.toNamed(AppRoutes.skillsManagement),
                    icon: const Icon(
                      Icons.auto_awesome_outlined,
                      color: AppColors.champagneGold,
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndControls(
    BuildContext context, {
    required ExploreFilterState activeFilters,
    required ExploreSortOption activeSort,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller.searchController,
            onChanged: controller.onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search skills, mentors, or "near me"...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.searchQuery.value.isNotEmpty
                  ? IconButton(
                      onPressed: controller.clearSearch,
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Clear search',
                    )
                  : null,
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: activeFilters.hasActiveFilters
              ? AppColors.royalPlum
              : AppColors.pureWhite,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () => _openFilterSheet(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: activeFilters.hasActiveFilters
                      ? AppColors.royalPlum
                      : AppColors.warmBeige,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 19,
                    color: activeFilters.hasActiveFilters
                        ? AppColors.pureWhite
                        : AppColors.royalPlum,
                  ),
                  if (activeFilters.hasActiveFilters) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.champagneGold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${activeFilters.activeCount}',
                        style: const TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickSearchChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ExploreController.quickSearchExamples.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final example = ExploreController.quickSearchExamples[index];
          final selected =
              controller.searchQuery.value.trim().toLowerCase() ==
                  example.toLowerCase();
          return ActionChip(
            backgroundColor:
                selected ? AppColors.paleLavender : AppColors.pureWhite,
            side: BorderSide(
              color: selected ? AppColors.royalPlum : AppColors.warmBeige,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            label: Text(
              example,
              style: const TextStyle(
                color: AppColors.darkPlum,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              if (selected) {
                controller.clearSearch();
              } else {
                controller.applyExampleSearch(example);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildCategoryStrip(ExploreFilterState activeFilters) {
    final selectedCategory = activeFilters.category ?? 'All';

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: selectedCategory == 'All',
              showCheckmark: false,
              onSelected: (_) => controller.setCategory('All'),
            ),
          ),
          ...controller.categories.map((cat) {
            final isSelected =
                selectedCategory.toLowerCase() == cat.name.toLowerCase();
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(
                  cat.icon,
                  size: 16,
                  color: isSelected ? AppColors.royalPlum : cat.color,
                ),
                label: Text(cat.name),
                selected: isSelected,
                showCheckmark: false,
                onSelected: (_) => controller.setCategory(cat.name),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResultsHeader({
    required int count,
    required ExploreFilterState activeFilters,
    required ExploreSortOption activeSort,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$count ${count == 1 ? 'skill partner' : 'skill partners'} found',
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        PopupMenuButton<ExploreSortOption>(
          initialValue: activeSort,
          onSelected: controller.setSortOption,
          itemBuilder: (_) => ExploreSortOption.values
              .map(
                (option) => PopupMenuItem<ExploreSortOption>(
                  value: option,
                  child: Row(
                    children: [
                      if (option == activeSort)
                        const Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: AppColors.royalPlum,
                        )
                      else
                        const SizedBox(width: 17),
                      const SizedBox(width: 8),
                      Text(option.label),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warmBeige),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.sort_rounded,
                  size: 15,
                  color: AppColors.royalPlum,
                ),
                const SizedBox(width: 5),
                Text(
                  activeSort.label,
                  style: const TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ExploreFilterState activeFilters) {
    final hasFiltering =
        activeFilters.hasActiveFilters || controller.searchQuery.value.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.card(radius: 22),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.paleLavender,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_outlined,
              size: 30,
              color: AppColors.royalPlum,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasFiltering
                ? 'No matching skill partners'
                : 'No skill partners available yet',
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFiltering
                ? 'Try widening your distance, rating, or availability filters, or clear your search.'
                : 'As more learners and mentors complete their profiles, they will appear here automatically.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          if (hasFiltering) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: controller.clearAllFilters,
              child: const Text('Reset All Filters'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.card(radius: 22),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.terracotta.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              size: 30,
              color: AppColors.terracotta,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Permissions Required',
            style: TextStyle(
              color: AppColors.darkPlum,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: controller.refreshDiscovery,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
