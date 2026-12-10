import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/skill_model.dart';
import '../../../widgets/responsive_layout.dart';
import '../controllers/skills_controller.dart';
import '../widgets/skill_detail_card.dart';
import '../widgets/skill_form_sheet.dart';
import '../widgets/suggest_skill_dialog.dart';

class SkillsManagementView extends GetView<SkillsController> {
  const SkillsManagementView({super.key});

  Future<void> _openSkillForm(
    BuildContext context, {
    required bool isTeaching,
    SkillModel? existingSkill,
    bool isEditing = false,
  }) async {
    final result = await showSkillFormSheet(
      context,
      isTeaching: isTeaching,
      existingSkill: existingSkill,
      isEditing: isEditing,
      categories: controller.categories.toList(),
      catalogItems: controller.catalogItems.toList(),
      communitySuggestions: controller.communitySuggestions,
      onSuggestSkill: controller.suggestNewSkill,
    );
    if (result == null) return;

    await controller.saveSkill(
      result,
      isTeaching: isTeaching,
      isEditing: isEditing,
    );
  }

  Future<void> _openSuggestDialog(BuildContext context) async {
    final draft = await showSuggestSkillDialog(
      context,
      categoryOptions: controller.availableCategoryNames,
    );
    if (draft == null) return;

    final created = await controller.suggestNewSkill(
      name: draft.name,
      category: draft.category,
      description: draft.description,
    );
    if (created == null || !context.mounted) return;

    final prefilled = SkillModel(
      id: SkillModel.generateId(created.name),
      name: created.name,
      category: created.category,
      experience: 'Intermediate',
      description: created.description,
      isSuggested: true,
    );
    await _openSkillForm(
      context,
      isTeaching: controller.isTeachingTab,
      existingSkill: prefilled,
      isEditing: false,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SkillModel skill, {
    required bool isTeaching,
  }) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Skill'),
        content: Text(
          'Remove "${skill.name}" from your ${isTeaching ? 'teaching' : 'learning'} skills?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await controller.deleteSkill(skill, isTeaching: isTeaching);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: Column(
          children: [
            Container(
              color: AppColors.royalPlum,
              child: SafeArea(
                bottom: false,
                child: ResponsiveCenter(
                  maxWidth: ResponsiveBreakpoints.contentMaxWidth(
                    screenWidth,
                    phoneMax: 620,
                    tabletMax: 860,
                    desktopMax: 1080,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 4 : 10,
                      6,
                      isCompact ? 8 : 14,
                      10,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Get.back<void>(),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: AppColors.pureWhite,
                            size: 20,
                          ),
                        ),
                        const Expanded(
                          child: Text(
                            'Skills Management',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.pureWhite,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Suggest a new skill',
                          onPressed: () => _openSuggestDialog(context),
                          icon: const Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.champagneGold,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.royalPlum,
                      ),
                    );
                  }

                  final isTeaching = controller.isTeachingTab;
                  final skills = controller.filteredSkills(isTeaching);

                  return SingleChildScrollView(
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
                          _buildModeSwitcher(),
                          const SizedBox(height: 16),
                          _buildCategoryShowcase(),
                          const SizedBox(height: 14),
                          TextField(
                            controller: controller.searchController,
                            onChanged: controller.setSearchQuery,
                            decoration: InputDecoration(
                              hintText:
                                  'Search your skills by name or category...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon:
                                  controller.searchQuery.value.isNotEmpty
                                      ? IconButton(
                                          onPressed: controller.clearFilters,
                                          icon: const Icon(Icons.close_rounded),
                                          tooltip: 'Clear search',
                                        )
                                      : null,
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (skills.isEmpty)
                            _buildEmptyState(context, isTeaching: isTeaching)
                          else
                            ResponsiveCardGrid(
                              children: skills
                                  .map(
                                    (skill) => SkillDetailCard(
                                      skill: skill,
                                      isTeaching: isTeaching,
                                      onEdit: () => _openSkillForm(
                                        context,
                                        isTeaching: isTeaching,
                                        existingSkill: skill,
                                        isEditing: true,
                                      ),
                                      onDelete: () => _confirmDelete(
                                        context,
                                        skill,
                                        isTeaching: isTeaching,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 12),
            decoration: const BoxDecoration(
              color: AppColors.pureWhite,
              border: Border(top: BorderSide(color: AppColors.warmBeige)),
            ),
            child: ResponsiveCenter(
              maxWidth: ResponsiveBreakpoints.contentMaxWidth(
                screenWidth,
                phoneMax: 620,
                tabletMax: 860,
                desktopMax: 1080,
              ),
              child: Obx(() {
                final isTeaching = controller.isTeachingTab;
                return Row(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () => _openSuggestDialog(context),
                          style: AppButtonStyles.secondary.copyWith(
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(horizontal: 10),
                            ),
                          ),
                          icon: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 17,
                          ),
                          label: const Text(
                            'Suggest',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () => _openSkillForm(
                            context,
                            isTeaching: isTeaching,
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: Text(
                            isTeaching ? 'Add Teaching' : 'Add Learning',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppDecorations.card(radius: 16),
      child: Row(
        children: [
          Expanded(
            child: _TabPill(
              label: 'Teaching (${controller.teachingSkills.length})',
              selected: controller.activeTab.value == 0,
              onTap: () => controller.setActiveTab(0),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _TabPill(
              label: 'Learning (${controller.learningSkills.length})',
              selected: controller.activeTab.value == 1,
              onTap: () => controller.setActiveTab(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryShowcase() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Skill Categories',
          style: TextStyle(
            color: AppColors.darkPlum,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _CategoryFilterCard(
                title: 'All',
                subtitle: 'All categories',
                icon: Icons.apps_rounded,
                accentColor: AppColors.royalPlum,
                selected: controller.selectedCategoryFilter.value == 'All',
                onTap: () => controller.setCategoryFilter('All'),
              ),
              ...controller.categories.map((cat) {
                final selected =
                    controller.selectedCategoryFilter.value == cat.name;
                return Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: _CategoryFilterCard(
                    title: cat.name,
                    subtitle: cat.tagline,
                    icon: cat.icon,
                    accentColor: cat.color,
                    selected: selected,
                    onTap: () => controller.setCategoryFilter(cat.name),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required bool isTeaching,
  }) {
    final hasFilter = controller.selectedCategoryFilter.value != 'All' ||
        controller.searchQuery.value.trim().isNotEmpty;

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
              Icons.auto_awesome_rounded,
              size: 28,
              color: AppColors.royalPlum,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasFilter
                ? 'No matching skills'
                : isTeaching
                    ? 'No teaching skills yet'
                    : 'No learning skills yet',
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilter
                ? 'Try clearing your search/category filter or suggest a new skill.'
                : isTeaching
                    ? 'Add skills you can teach with your experience, availability, and session duration.'
                    : 'Add skills you want to learn so mentors can match with your schedule.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (hasFilter)
            OutlinedButton(
              onPressed: controller.clearFilters,
              child: const Text('Clear Filters'),
            )
          else
            ElevatedButton.icon(
              onPressed: () => _openSkillForm(context, isTeaching: isTeaching),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                isTeaching ? 'Add Teaching Skill' : 'Add Learning Skill',
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.royalPlum : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? AppColors.pureWhite : AppColors.mutedGrey,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterCard extends StatelessWidget {
  const _CategoryFilterCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.paleLavender : AppColors.pureWhite,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 158,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.royalPlum : AppColors.warmBeige,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? AppColors.royalPlum : accentColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppColors.mutedPlum : AppColors.mutedGrey,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
