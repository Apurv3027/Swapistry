import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/confirm_logout_dialog.dart';
import '../../../widgets/gradient_shell.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/role_selector_cards.dart';
import '../../../widgets/skill_pill_chip.dart';
import '../../skills/widgets/skill_form_sheet.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  String _stepTitleForKey(String key) {
    switch (key) {
      case 'teach':
        return 'Teach Skills';
      case 'learn':
        return 'Learn Skills';
      default:
        return 'Setup Profile';
    }
  }

  void _showImageSourceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.royalPlum,
              ),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.pickAndUploadProfileImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.royalPlum,
              ),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.pickAndUploadProfileImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;
    final verticalTopPad = isCompact ? 16.0 : 24.0;
    final verticalBottomPad = isCompact ? 16.0 : 22.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        resizeToAvoidBottomInset: true,
        body: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.royalPlum,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: ResponsiveCenter(
                  maxWidth: 580,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 6 : 12,
                      6,
                      isCompact ? 14 : 20,
                      14,
                    ),
                    child: Obx(() {
                      final keys = controller.stepKeys;
                      final step = controller.currentStep.value.clamp(
                        0,
                        keys.length - 1,
                      );
                      final stepKey = keys[step];
                      return Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  if (step > 0) {
                                    controller.previousStep();
                                  } else if (canPop) {
                                    Get.back<void>();
                                  } else {
                                    confirmAndLogout(context, controller.logout);
                                  }
                                },
                                icon: Icon(
                                  step > 0 || canPop
                                      ? Icons.arrow_back_ios_new_rounded
                                      : Icons.logout_rounded,
                                  color: AppColors.pureWhite,
                                  size: 20,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _stepTitleForKey(stepKey),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.pureWhite,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 48,
                                child: Text(
                                  '${step + 1} of ${keys.length}',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    color: AppColors.paleLavender,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 24 : 42,
                            ),
                            child: Row(
                              children: List.generate(keys.length, (index) {
                                final isFilled = index <= step;
                                return Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isFilled
                                          ? AppColors.champagneGold
                                          : AppColors.pureWhite.withValues(
                                              alpha: 0.25,
                                            ),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, bodyConstraints) {
                    final minBodyHeight = (bodyConstraints.maxHeight -
                            verticalTopPad -
                            verticalBottomPad)
                        .clamp(0.0, double.infinity);

                    return SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        verticalTopPad,
                        horizontalPad,
                        verticalBottomPad,
                      ),
                      child: ResponsiveCenter(
                        maxWidth: 560,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: minBodyHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Obx(() {
                                switch (controller.currentStepKey) {
                                  case 'profile':
                                    return _buildProfileStep(
                                      context,
                                      isCompact: isCompact,
                                      screenWidth: screenWidth,
                                    );
                                  case 'teach':
                                    return _buildSkillsStep(
                                      context,
                                      title: 'What Skills Can\nYou Teach?',
                                      subtitle:
                                          'Choose as many skills as you can share — learners will discover you by these.',
                                      isTeaching: true,
                                      selectedLevel:
                                          controller.selectedTeachingLevel,
                                      customController: controller
                                          .customTeachingSkillController,
                                      selectedSkills: controller.teachingSkills,
                                      onToggle: controller.toggleTeachingSkill,
                                      onAddCustom:
                                          controller.addCustomTeachingSkill,
                                      isSelected:
                                          controller.isTeachingSkillSelected,
                                      isCompact: isCompact,
                                    );
                                  default:
                                    return _buildSkillsStep(
                                      context,
                                      title: 'What Are Your\nLearning Goals?',
                                      subtitle:
                                          'Choose as many topics as you\'d like — we\'ll use this to personalize your matches.',
                                      isTeaching: false,
                                      selectedLevel:
                                          controller.selectedLearningLevel,
                                      customController: controller
                                          .customLearningSkillController,
                                      selectedSkills:
                                          controller.learningSkills,
                                      onToggle: controller.toggleLearningSkill,
                                      onAddCustom:
                                          controller.addCustomLearningSkill,
                                      isSelected:
                                          controller.isLearningSkillSelected,
                                      isCompact: isCompact,
                                    );
                                }
                              }),
                              const SizedBox(height: 24),
                              Obx(
                                () => GradientActionButton(
                                  label: controller.isLastStep
                                      ? 'Complete Setup'
                                      : 'Next',
                                  isLoading: controller.isLoading.value,
                                  onPressed: controller.nextStep,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileStep(
    BuildContext context, {
    required bool isCompact,
    required double screenWidth,
  }) {
    final useTwoColLocation = screenWidth >= 480;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tell Us About\nYourself',
          style: TextStyle(
            color: AppColors.darkPlum,
            fontSize: isCompact ? 23 : 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add your profile photo and location so skill partners nearby can connect with you.',
          style: TextStyle(
            color: AppColors.mutedGrey,
            fontSize: isCompact ? 13 : 14,
            height: 1.4,
          ),
        ),
        SizedBox(height: isCompact ? 16 : 22),
        Center(
          child: Obx(() {
            final localPath = controller.selectedImagePath.value;
            final remoteUrl = controller.profileImageUrl.value;

            ImageProvider? imageProvider;
            if (localPath.isNotEmpty) {
              imageProvider = FileImage(File(localPath));
            } else if (remoteUrl.isNotEmpty) {
              imageProvider = NetworkImage(remoteUrl);
            }

            return Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.champagneGold,
                      width: 2.2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: isCompact ? 40 : 46,
                    backgroundColor: AppColors.paleLavender,
                    backgroundImage: imageProvider,
                    child: imageProvider == null
                        ? Icon(
                            Icons.person_outline,
                            size: isCompact ? 36 : 42,
                            color: AppColors.royalPlum,
                          )
                        : null,
                  ),
                ),
                if (controller.isUploadingImage.value)
                  const Positioned.fill(
                    child: CircleAvatar(
                      backgroundColor: Colors.black45,
                      child: CircularProgressIndicator(
                        color: AppColors.champagneGold,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.pureWhite,
                      border: Border.all(color: AppColors.warmBeige),
                    ),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.pureWhite,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        color: AppColors.royalPlum,
                        icon: const Icon(Icons.camera_alt_outlined),
                        onPressed: () => _showImageSourceSheet(context),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: controller.isUploadingImage.value
                ? null
                : () => _showImageSourceSheet(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.mutedPlum),
            child: const Text(
              'Upload Profile Picture',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(isCompact ? 14 : 18),
          decoration: AppDecorations.card(radius: 24, withShadow: true),
          child: Column(
            children: [
              TextField(
                controller: controller.fullNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'Enter your full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller.bioController,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Short Bio (Optional)',
                  hintText: 'What do you love teaching or learning?',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
              ),
              const SizedBox(height: 16),
              _buildLocationSection(useTwoColLocation: useTwoColLocation),
              Obx(() {
                if (!controller.isEditMode.value) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),
                    const Text(
                      'Your Roles',
                      style: TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...RoleMetadata.all.map(
                      (role) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RoleSelectionTile(
                          role: role,
                          selected: controller.selectedRoles.contains(
                            role.keyName,
                          ),
                          onTap: () => controller.toggleRole(role.keyName),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocationSection({required bool useTwoColLocation}) {
    final cityField = TextField(
      controller: controller.cityController,
      textInputAction: TextInputAction.next,
      onChanged: controller.onCityChanged,
      decoration: const InputDecoration(
        labelText: 'City *',
        hintText: 'e.g. Ahmedabad',
        prefixIcon: Icon(Icons.location_city_outlined),
      ),
    );

    final countryField = TextField(
      controller: controller.countryController,
      textInputAction: TextInputAction.done,
      onChanged: controller.onCountryChanged,
      decoration: const InputDecoration(
        labelText: 'Country *',
        hintText: 'e.g. India',
        prefixIcon: Icon(Icons.public_outlined),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Location',
                style: TextStyle(
                  color: AppColors.darkPlum,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Obx(() {
              final detecting = controller.isDetectingLocation.value;
              return OutlinedButton.icon(
                onPressed: detecting ? null : controller.detectCurrentLocation,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.paleLavender.withValues(alpha: 0.45),
                  foregroundColor: AppColors.royalPlum,
                  side: const BorderSide(color: AppColors.warmBeige),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: detecting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.royalPlum,
                        ),
                      )
                    : const Icon(Icons.my_location_rounded, size: 15),
                label: Text(
                  detecting ? 'Detecting...' : 'Use Current Location',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 10),
        if (useTwoColLocation)
          Row(
            children: [
              Expanded(child: cityField),
              const SizedBox(width: 12),
              Expanded(child: countryField),
            ],
          )
        else ...[
          cityField,
          const SizedBox(height: 14),
          countryField,
        ],
        Obx(() {
          final searching = controller.isSearchingLocations.value;
          final suggestions = controller.locationSuggestions;
          if (!searching && suggestions.isEmpty) {
            return const SizedBox.shrink();
          }

          return Container(
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: AppColors.softIvory,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warmBeige),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (searching)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.royalPlum,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Finding matching cities...',
                          style: TextStyle(
                            color: AppColors.mutedGrey,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 6, 2),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Suggestions',
                            style: TextStyle(
                              color: AppColors.mutedGrey,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.dismissLocationSuggestions,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.mutedGrey,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          tooltip: 'Dismiss suggestions',
                        ),
                      ],
                    ),
                  ),
                  ...suggestions.asMap().entries.map((entry) {
                    final index = entry.key;
                    final suggestion = entry.value;
                    final subtitleParts = [
                      if (suggestion.state.isNotEmpty &&
                          suggestion.state.toLowerCase() !=
                              suggestion.city.toLowerCase())
                        suggestion.state,
                      suggestion.country,
                    ].join(', ');

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (index > 0)
                          const Divider(height: 1, color: AppColors.warmBeige),
                        InkWell(
                          onTap: () =>
                              controller.applyLocationSuggestion(suggestion),
                          borderRadius: index == suggestions.length - 1
                              ? const BorderRadius.vertical(
                                  bottom: Radius.circular(14),
                                )
                              : BorderRadius.zero,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 17,
                                  color: AppColors.royalPlum,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        suggestion.city,
                                        style: const TextStyle(
                                          color: AppColors.darkPlum,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (subtitleParts.isNotEmpty)
                                        Text(
                                          subtitleParts,
                                          style: const TextStyle(
                                            color: AppColors.mutedGrey,
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSkillsStep(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isTeaching,
    required RxString selectedLevel,
    required TextEditingController customController,
    required RxList<Map<String, dynamic>> selectedSkills,
    required void Function(String name) onToggle,
    required VoidCallback onAddCustom,
    required bool Function(String name) isSelected,
    required bool isCompact,
  }) {
    final customSelected = selectedSkills.where((skill) {
      final name = (skill['name'] as String? ?? '').toLowerCase();
      return !OnboardingController.suggestedSkills.any(
        (suggested) => suggested.toLowerCase() == name,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppColors.darkPlum,
            fontSize: isCompact ? 23 : 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            color: AppColors.mutedGrey,
            fontSize: isCompact ? 13 : 14,
            height: 1.4,
          ),
        ),
        SizedBox(height: isCompact ? 16 : 22),
        Wrap(
          spacing: isCompact ? 8 : 10,
          runSpacing: isCompact ? 10 : 12,
          children: [
            ...OnboardingController.suggestedSkills.map((skill) {
              final active = isSelected(skill);
              return SkillPillChip(
                label: skill,
                selected: active,
                onTap: () => onToggle(skill),
              );
            }),
            ...customSelected.map((skill) {
              final name = skill['name'] as String? ?? '';
              return SkillPillChip(
                label: name,
                subtitle: skill['level'] as String?,
                selected: true,
                onTap: () => onToggle(name),
                onDelete: () => onToggle(name),
              );
            }),
          ],
        ),
        SizedBox(height: isCompact ? 16 : 22),
        Container(
          padding: EdgeInsets.all(isCompact ? 12 : 14),
          decoration: AppDecorations.card(radius: 20, withShadow: true),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedLevel.value,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Proficiency Level for New Skills',
                  isDense: true,
                ),
                items: OnboardingController.skillLevels
                    .map(
                      (level) =>
                          DropdownMenuItem(value: level, child: Text(level)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) selectedLevel.value = value;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: customController,
                      decoration: const InputDecoration(
                        labelText: 'Add a custom skill',
                        hintText: 'e.g. Chess, Kotlin, Cooking',
                        isDense: true,
                      ),
                      onSubmitted: (_) => onAddCustom(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: onAddCustom,
                    style: AppButtonStyles.secondary.copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      ),
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final skill = await showSkillFormSheet(
                      context,
                      isTeaching: isTeaching,
                      onSuggestSkill: controller.suggestNewSkill,
                    );
                    if (skill != null) {
                      controller.upsertDetailedSkill(
                        skill,
                        isTeaching: isTeaching,
                      );
                    }
                  },
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: const Text(
                    'Add Detailed Skill / Suggest New',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
