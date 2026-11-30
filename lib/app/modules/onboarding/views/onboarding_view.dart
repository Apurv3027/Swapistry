import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../widgets/confirm_logout_dialog.dart';
import '../../../widgets/gradient_shell.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/role_selector_cards.dart';
import '../../../widgets/skill_pill_chip.dart';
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
                color: AppColors.oxfordBlue,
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
                color: AppColors.oxfordBlue,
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
    final screenSize = MediaQuery.sizeOf(context);
    final viewPadding = MediaQuery.paddingOf(context);
    final screenWidth = screenSize.width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;
    final stableMinBodyHeight =
        (screenSize.height -
                viewPadding.top -
                viewPadding.bottom -
                (isCompact ? 124 : 140))
            .clamp(0.0, double.infinity);

    return GradientShell(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              ResponsiveCenter(
                maxWidth: 580,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 6 : 12,
                    8,
                    isCompact ? 14 : 20,
                    4,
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
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _stepTitleForKey(stepKey),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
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
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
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
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.35),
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
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    isCompact ? 16 : 24,
                    horizontalPad,
                    isCompact ? 16 : 22,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: stableMinBodyHeight,
                    ),
                    child: ResponsiveCenter(
                      maxWidth: 560,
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
                                  title: 'What Skills Can\nYou Teach?',
                                  subtitle:
                                      'Choose as many skills as you can share — learners will discover you by these.',
                                  selectedLevel:
                                      controller.selectedTeachingLevel,
                                  customController:
                                      controller.customTeachingSkillController,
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
                                  title: 'What Are Your\nLearning Goals?',
                                  subtitle:
                                      'Choose as many topics as you\'d like — we\'ll use this to personalize your matches.',
                                  selectedLevel:
                                      controller.selectedLearningLevel,
                                  customController:
                                      controller.customLearningSkillController,
                                  selectedSkills: controller.learningSkills,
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
                ),
              ),
            ],
          ),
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
            color: Colors.white,
            fontSize: isCompact ? 23 : 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add your profile photo and location so skill partners nearby can connect with you.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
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
                      color: Colors.white.withValues(alpha: 0.8),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: isCompact ? 40 : 46,
                    backgroundColor: AppColors.alabaster,
                    backgroundImage: imageProvider,
                    child: imageProvider == null
                        ? Icon(
                            Icons.person_outline,
                            size: isCompact ? 36 : 42,
                            color: AppColors.oxfordBlue,
                          )
                        : null,
                  ),
                ),
                if (controller.isUploadingImage.value)
                  const Positioned.fill(
                    child: CircleAvatar(
                      backgroundColor: Colors.black45,
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 17,
                      color: AppColors.oxfordBlue,
                      icon: const Icon(Icons.camera_alt_outlined),
                      onPressed: () => _showImageSourceSheet(context),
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
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text(
              'Upload Profile Picture',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(isCompact ? 14 : 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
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
              const SizedBox(height: 14),
              if (useTwoColLocation)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.cityController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'City *',
                          hintText: 'e.g. Ahmedabad',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: controller.countryController,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Country *',
                          hintText: 'e.g. India',
                          prefixIcon: Icon(Icons.public_outlined),
                        ),
                      ),
                    ),
                  ],
                )
              else ...[
                TextField(
                  controller: controller.cityController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'City *',
                    hintText: 'e.g. Ahmedabad',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller.countryController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Country *',
                    hintText: 'e.g. India',
                    prefixIcon: Icon(Icons.public_outlined),
                  ),
                ),
              ],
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
                        color: AppColors.midnight,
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

  Widget _buildSkillsStep({
    required String title,
    required String subtitle,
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
            color: Colors.white,
            fontSize: isCompact ? 23 : 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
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
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
          ),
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
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
