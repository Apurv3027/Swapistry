import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/skill_model.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/confirm_logout_dialog.dart';
import '../../../widgets/gradient_shell.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/role_selector_cards.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../chat/views/chat_list_view.dart';
import '../../explore/views/explore_view.dart';
import '../../matches/controllers/matches_controller.dart';
import '../../matches/views/matches_view.dart';
import '../../skills/widgets/skill_detail_card.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/profile_statistics_section.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;
    final isWideTablet = screenWidth >= ResponsiveBreakpoints.wideTablet;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Obx(() {
        final tabIndex = controller.currentTab.value;
        final incomingCount = Get.isRegistered<MatchesController>()
            ? Get.find<MatchesController>().incomingRequestCount
            : 0;
        final unreadChatCount = Get.isRegistered<ChatListController>()
            ? Get.find<ChatListController>().totalUnreadCount
            : 0;
        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: IndexedStack(
            index: tabIndex,
            children: [
              const ExploreView(embedded: true),
              const MatchesView(embedded: true),
              const ChatListView(embedded: true),
              _buildProfileTab(
                context,
                horizontalPad: horizontalPad,
                isCompact: isCompact,
                isWideTablet: isWideTablet,
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.warmBeige)),
            ),
            child: NavigationBar(
              selectedIndex: tabIndex,
              onDestinationSelected: controller.setTab,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore_rounded),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: incomingCount > 0,
                    label: Text('$incomingCount'),
                    backgroundColor: AppColors.terracotta,
                    textColor: AppColors.pureWhite,
                    child: const Icon(Icons.auto_awesome_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: incomingCount > 0,
                    label: Text('$incomingCount'),
                    backgroundColor: AppColors.terracotta,
                    textColor: AppColors.pureWhite,
                    child: const Icon(Icons.auto_awesome_rounded),
                  ),
                  label: 'Matches',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: unreadChatCount > 0,
                    label: Text('$unreadChatCount'),
                    backgroundColor: AppColors.royalPlum,
                    textColor: AppColors.pureWhite,
                    child: const Icon(Icons.chat_bubble_outline_rounded),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: unreadChatCount > 0,
                    label: Text('$unreadChatCount'),
                    backgroundColor: AppColors.royalPlum,
                    textColor: AppColors.pureWhite,
                    child: const Icon(Icons.chat_bubble_rounded),
                  ),
                  label: 'Chat',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProfileTab(
    BuildContext context, {
    required double horizontalPad,
    required bool isCompact,
    required bool isWideTablet,
  }) {
    return Column(
      children: [
        Container(
          color: AppColors.royalPlum,
          child: SafeArea(
            bottom: false,
            child: ResponsiveCenter(
              maxWidth: isWideTablet ? 920 : 600,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 8 : 16,
                  6,
                  isCompact ? 8 : 12,
                  8,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 48),
                    const Expanded(
                      child: Text(
                        'Swapistry',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Logout',
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.pureWhite,
                      ),
                      onPressed: () =>
                          confirmAndLogout(context, controller.logout),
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
                            color: AppColors.darkPlum,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: controller.loadProfile,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: controller.loadProfile,
                color: AppColors.royalPlum,
                backgroundColor: AppColors.pureWhite,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        18,
                        horizontalPad,
                        24,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 42).clamp(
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
        ),
      ],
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
        SizedBox(height: isCompact ? 18 : 22),
        ProfileStatisticsSection(
          statistics: profile.statistics,
          isCompact: isCompact,
        ),
        if (profile.bio.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildAboutSection(profile.bio),
        ],
        if (showTeach) ...[
          const SizedBox(height: 22),
          _buildSkillSection(
            title: 'Skills I Teach',
            emptyText: 'No teaching skills added yet.',
            skills: profile.teachingSkillModels,
            isTeaching: true,
          ),
        ],
        if (showLearn) ...[
          const SizedBox(height: 22),
          _buildSkillSection(
            title: 'Skills I Want to Learn',
            emptyText: 'No learning skills added yet.',
            skills: profile.learningSkillModels,
            isTeaching: false,
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.swaps),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.royalPlum,
              foregroundColor: AppColors.pureWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            icon: const Icon(Icons.swap_horiz_rounded, size: 20),
            label: const Text(
              'Swap Management & History',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.sessions),
            style: AppButtonStyles.secondary.copyWith(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
            icon: const Icon(Icons.calendar_month_rounded, size: 20),
            label: const Text(
              'Session Calendar & Schedule',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.skillsManagement),
            style: AppButtonStyles.secondary.copyWith(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
            icon: const Icon(Icons.auto_awesome_outlined, size: 19),
            label: const Text(
              'Manage Skills & Categories',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 12),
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
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Get.toNamed(AppRoutes.swaps),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalPlum,
                    foregroundColor: AppColors.pureWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 20),
                  label: const Text(
                    'Swap Management & History',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Get.toNamed(AppRoutes.sessions),
                  style: AppButtonStyles.secondary.copyWith(
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 20),
                  label: const Text(
                    'Session Calendar & Schedule',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Get.toNamed(AppRoutes.skillsManagement),
                  style: AppButtonStyles.secondary.copyWith(
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 19),
                  label: const Text(
                    'Manage Skills & Categories',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 22),
              ProfileStatisticsSection(
                statistics: profile.statistics,
                isCompact: isCompact,
              ),
              if (showTeach) ...[
                const SizedBox(height: 22),
                _buildSkillSection(
                  title: 'Skills I Teach',
                  emptyText: 'No teaching skills added yet.',
                  skills: profile.teachingSkillModels,
                  isTeaching: true,
                ),
              ],
              if (showLearn) ...[
                const SizedBox(height: 22),
                _buildSkillSection(
                  title: 'Skills I Want to Learn',
                  emptyText: 'No learning skills added yet.',
                  skills: profile.learningSkillModels,
                  isTeaching: false,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader(UserModel profile, {required bool isCompact}) {
    final locationText = profile.locationDisplay;

    return Container(
      padding: EdgeInsets.all(isCompact ? 16 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.royalPlum, AppColors.mutedPlum],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.royalPlum.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.champagneGold,
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: isCompact ? 30 : 34,
              backgroundColor: AppColors.paleLavender,
              backgroundImage: profile.profileImageUrl.isNotEmpty
                  ? NetworkImage(profile.profileImageUrl)
                  : null,
              child: profile.profileImageUrl.isEmpty
                  ? Icon(
                      Icons.person_outline,
                      size: isCompact ? 28 : 32,
                      color: AppColors.royalPlum,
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
                    color: AppColors.pureWhite,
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
                    color: AppColors.paleLavender,
                    fontSize: isCompact ? 12.5 : 13.5,
                  ),
                ),
                const SizedBox(height: 8),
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
                        color: AppColors.champagneGold.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.champagneGold.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        profile.roleLabel,
                        style: const TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (locationText.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.champagneGold,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              locationText,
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRoleCard(UserModel profile) {
    final activeCards = [
      if (profile.isTeacher) RoleMetadata.teacher,
      if (profile.isLearner) RoleMetadata.learner,
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: activeCards.map((role) {
          final isLast = role == activeCards.last;
          final roleColor = role.keyName == UserRoles.teacher
              ? AppColors.terracotta
              : AppColors.royalPlum;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(role.icon, size: 18, color: roleColor),
                    const SizedBox(width: 8),
                    Text(
                      '${role.title} Mode',
                      style: const TextStyle(
                        color: AppColors.darkPlum,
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
                            color: AppColors.softIvory,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warmBeige),
                          ),
                          child: Text(
                            item,
                            style: const TextStyle(
                              color: AppColors.mutedGrey,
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
      decoration: AppDecorations.card(radius: 24, withShadow: true),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.champagneGold.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: AppColors.royalPlum,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Skill Credits',
              style: TextStyle(
                color: AppColors.darkPlum,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.royalPlum,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.champagneGold.withValues(alpha: 0.65),
              ),
            ),
            child: Text(
              '${profile.credits}',
              style: const TextStyle(
                color: AppColors.pureWhite,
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
            color: AppColors.darkPlum,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppDecorations.card(radius: 20),
          child: Text(
            bio,
            style: const TextStyle(
              color: AppColors.darkPlum,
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
    required List<SkillModel> skills,
    required bool isTeaching,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.darkPlum,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => Get.toNamed(
                AppRoutes.skillsManagement,
                arguments: {'initialTab': isTeaching ? 0 : 1},
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.royalPlum,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: const Text(
                'Manage',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (skills.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppDecorations.card(radius: 18),
            child: Text(
              emptyText,
              style: const TextStyle(color: AppColors.mutedGrey),
            ),
          )
        else
          ...skills.map(
            (skill) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SkillDetailCard(
                skill: skill,
                isTeaching: isTeaching,
                onEdit: () => Get.toNamed(
                  AppRoutes.skillsManagement,
                  arguments: {'initialTab': isTeaching ? 0 : 1},
                ),
              ),
            ),
          ),
      ],
    );
  }
}
