import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/confirm_logout_dialog.dart';
import '../../../widgets/gradient_shell.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/role_selector_cards.dart';
import '../../../widgets/skill_pill_chip.dart';
import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;
    final isWideTablet = screenWidth >= ResponsiveBreakpoints.wideTablet;

    return GradientShell(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              ResponsiveCenter(
                maxWidth: isWideTablet ? 920 : 600,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 8 : 16,
                    8,
                    isCompact ? 8 : 12,
                    6,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 48),
                      const Expanded(
                        child: Text(
                          'Swapistry',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Logout',
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () =>
                            confirmAndLogout(context, controller.logout),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  }

                  final profile = controller.userProfile.value;
                  if (profile == null) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Could not load your profile.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: controller.loadProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.oxfordBlue,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: controller.loadProfile,
                    color: AppColors.oxfordBlue,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            14,
                            horizontalPad,
                            24,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 38).clamp(
                                0.0,
                                double.infinity,
                              ),
                            ),
                            child: ResponsiveCenter(
                              maxWidth: isWideTablet ? 900 : 600,
                              child: isWideTablet
                                  ? _buildTabletLayout(
                                      profile,
                                      isCompact: isCompact,
                                    )
                                  : _buildPhoneLayout(
                                      profile,
                                      isCompact: isCompact,
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneLayout(UserModel profile, {required bool isCompact}) {
    final showTeach = profile.isTeacher;
    final showLearn = profile.isLearner;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildProfileHeader(profile, isCompact: isCompact),
        SizedBox(height: isCompact ? 16 : 20),
        _buildActiveRoleCard(profile),
        SizedBox(height: isCompact ? 16 : 20),
        _buildCreditsCard(profile),
        if (profile.bio.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildAboutSection(profile.bio),
        ],
        if (showTeach) ...[
          const SizedBox(height: 22),
          _buildSkillSection(
            title: 'Skills I Teach',
            emptyText: 'No teaching skills added yet.',
            skills: profile.teachingSkills,
            isCompact: isCompact,
          ),
        ],
        if (showLearn) ...[
          const SizedBox(height: 22),
          _buildSkillSection(
            title: 'Skills I Want to Learn',
            emptyText: 'No learning skills added yet.',
            skills: profile.learningSkills,
            isCompact: isCompact,
          ),
        ],
        const SizedBox(height: 28),
        GradientActionButton(
          label: 'Edit Profile & Skills',
          onPressed: () => Get.toNamed(
            AppRoutes.onboarding,
            arguments: const {'isEdit': true},
          ),
        ),
      ],
    );
  }

  Widget _buildTabletLayout(UserModel profile, {required bool isCompact}) {
    final showTeach = profile.isTeacher;
    final showLearn = profile.isLearner;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProfileHeader(profile, isCompact: isCompact),
              const SizedBox(height: 20),
              _buildCreditsCard(profile),
              if (profile.bio.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildAboutSection(profile.bio),
              ],
              const SizedBox(height: 24),
              GradientActionButton(
                label: 'Edit Profile & Skills',
                onPressed: () => Get.toNamed(
                  AppRoutes.onboarding,
                  arguments: const {'isEdit': true},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildActiveRoleCard(profile),
              if (showTeach) ...[
                const SizedBox(height: 22),
                _buildSkillSection(
                  title: 'Skills I Teach',
                  emptyText: 'No teaching skills added yet.',
                  skills: profile.teachingSkills,
                  isCompact: isCompact,
                ),
              ],
              if (showLearn) ...[
                const SizedBox(height: 22),
                _buildSkillSection(
                  title: 'Skills I Want to Learn',
                  emptyText: 'No learning skills added yet.',
                  skills: profile.learningSkills,
                  isCompact: isCompact,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader(UserModel profile, {required bool isCompact}) {
    final city = profile.location['city'] as String? ?? '';
    final country = profile.location['country'] as String? ?? '';
    final locationText = [
      city,
      country,
    ].where((part) => part.isNotEmpty).join(', ');

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: isCompact ? 30 : 34,
            backgroundColor: AppColors.alabaster,
            backgroundImage: profile.profileImageUrl.isNotEmpty
                ? NetworkImage(profile.profileImageUrl)
                : null,
            child: profile.profileImageUrl.isEmpty
                ? Icon(
                    Icons.person_outline,
                    size: isCompact ? 28 : 32,
                    color: AppColors.oxfordBlue,
                  )
                : null,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName.isNotEmpty
                    ? profile.fullName
                    : 'Swapistry Explorer',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isCompact ? 20 : 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                profile.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: isCompact ? 12.5 : 13.5,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      profile.roleLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (locationText.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRoleCard(UserModel profile) {
    final activeCards = [
      if (profile.isTeacher) RoleMetadata.teacher,
      if (profile.isLearner) RoleMetadata.learner,
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: activeCards.map((role) {
          final isLast = role == activeCards.last;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(role.icon, size: 18, color: AppColors.oxfordBlue),
                    const SizedBox(width: 8),
                    Text(
                      '${role.title} Mode',
                      style: const TextStyle(
                        color: AppColors.midnight,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: role.highlights
                      .map(
                        (item) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBackground,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.alabaster),
                          ),
                          child: Text(
                            item,
                            style: const TextStyle(
                              color: AppColors.steelBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCreditsCard(UserModel profile) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.alabaster,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: AppColors.oxfordBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Skill Credits',
              style: TextStyle(
                color: AppColors.midnight,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.oxfordBlue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${profile.credits}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(String bio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'About',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            bio,
            style: const TextStyle(
              color: AppColors.midnight,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkillSection({
    required String title,
    required String emptyText,
    required List<Map<String, dynamic>> skills,
    required bool isCompact,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (skills.isEmpty)
          Text(
            emptyText,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
          )
        else
          Wrap(
            spacing: isCompact ? 8 : 10,
            runSpacing: isCompact ? 10 : 12,
            children: skills
                .map(
                  (skill) => SkillPillChip(
                    label: skill['name'] as String? ?? '',
                    subtitle: skill['level'] as String?,
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}
