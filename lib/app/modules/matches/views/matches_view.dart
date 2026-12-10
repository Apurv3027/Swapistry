import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/responsive_layout.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../explore/models/explore_models.dart';
import '../../explore/widgets/explore_mentor_detail_sheet.dart';
import '../controllers/matches_controller.dart';
import '../models/smart_match_model.dart';
import '../widgets/active_swap_card.dart';
import '../widgets/smart_match_card.dart';
import '../widgets/swap_request_dialog.dart';

class MatchesView extends GetView<MatchesController> {
  const MatchesView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  Future<void> _openRequestDialog(
    BuildContext context,
    SmartMatchResult match,
  ) async {
    final me = controller.currentUser.value;
    if (me == null) return;

    final draft = await showSwapRequestDialog(
      context,
      currentUser: me,
      match: match,
    );
    if (draft == null) return;

    await controller.sendSwapRequest(
      match: match,
      skillYouOffer: draft.skillYouOffer,
      skillYouWant: draft.skillYouWant,
      sessionDuration: draft.sessionDuration,
      exchangeType: draft.exchangeType,
      sessionMode: draft.sessionMode,
      message: draft.message,
    );
  }

  void _openPartnerProfile(BuildContext context, SmartMatchResult match) {
    final candidate = ExploreCandidate(
      user: match.partner,
      teachingSkills: match.partner.teachingSkillModels,
      learningSkills: match.partner.learningSkillModels,
      matchedWantToLearn: match.theyTeachYouWant.map((s) => s.name).toList(),
      matchedCanTeachBack: match.youTeachTheyWant.map((s) => s.name).toList(),
      sameCity: match.sameCity,
      matchScore: match.score,
      distanceKm: match.distanceKm,
    );
    showExploreMentorDetailSheet(context, candidate: candidate);
  }

  void _openChatWithUser(UserModel partner) {
    final chatList = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put<ChatListController>(ChatListController());
    chatList.openChatWithUser(partner);
  }

  void _openChatFromSwap(SwapModel swap) {
    final myUid = controller.myUid;
    final chatList = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put<ChatListController>(ChatListController());
    chatList.openChatByUid(
      partnerUid: swap.partnerUid(myUid),
      fallbackName: swap.partnerName(myUid),
      fallbackPhotoUrl: swap.partnerPhotoUrl(myUid),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;

    final content = AnnotatedRegion<SystemUiOverlayStyle>(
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

              final section = controller.activeSection.value;
              final recs = controller.recommendations;
              final pending = controller.allPendingRequests;
              final active = controller.activeSwaps;

              return RefreshIndicator(
                onRefresh: controller.refreshMatches,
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
                        _buildSectionSwitcher(
                          recCount: recs.length,
                          requestCount: pending.length,
                          activeCount: active.length,
                        ),
                        const SizedBox(height: 14),
                        if (section == 0) ...[
                          _buildRecommendedFilterRow(recs.length),
                          const SizedBox(height: 12),
                          if (controller.errorMessage.value.isNotEmpty &&
                              recs.isEmpty)
                            _buildMessageCard(
                              icon: Icons.lock_outline_rounded,
                              title: 'Permissions Required',
                              body: controller.errorMessage.value,
                              actionLabel: 'Retry',
                              onAction: controller.refreshMatches,
                            )
                          else if (recs.isEmpty)
                            _buildMessageCard(
                              icon: Icons.auto_awesome_outlined,
                              title: 'No recommendations yet',
                              body: controller.perfectMatchesOnly.value
                                  ? 'No mutual two-way skill matches found yet. Try showing all skill matches or adding more skills.'
                                  : 'Add your teaching and learning skills so we can recommend complementary skill partners.',
                              actionLabel: 'Manage My Skills',
                              onAction: () =>
                                  Get.toNamed(AppRoutes.skillsManagement),
                            )
                          else
                            ResponsiveCardGrid(
                              children: recs
                                  .map(
                                    (match) => SmartMatchCard(
                                      match: match,
                                      myUid: controller.myUid,
                                      existingSwap:
                                          controller.openSwapWithPartner(
                                        match.partner.uid,
                                      ),
                                      onRequestSwap: () =>
                                          _openRequestDialog(context, match),
                                      onRespondToSwap: () {
                                        final swap =
                                            controller.openSwapWithPartner(
                                          match.partner.uid,
                                        );
                                        if (swap != null &&
                                            swap.isConfirmedActive) {
                                          controller.setSection(2);
                                        } else {
                                          controller.setSection(1);
                                        }
                                      },
                                      onViewProfile: () =>
                                          _openPartnerProfile(context, match),
                                      onChat: () =>
                                          _openChatWithUser(match.partner),
                                    ),
                                  )
                                  .toList(),
                            ),
                        ] else if (section == 1) ...[
                          if (pending.isEmpty)
                            _buildMessageCard(
                              icon: Icons.mark_email_read_outlined,
                              title: 'No pending swap requests',
                              body:
                                  'Send a request from Recommended matches. Both users must accept before a swap becomes active.',
                              actionLabel: 'Browse Matches',
                              onAction: () => controller.setSection(0),
                            )
                          else
                            ResponsiveCardGrid(
                              children: pending
                                  .map(
                                    (swap) => ActiveSwapCard(
                                      swap: swap,
                                      myUid: controller.myUid,
                                      isSubmitting:
                                          controller.isSubmitting.value,
                                      onAccept: () =>
                                          controller.acceptRequest(swap),
                                      onDecline: () =>
                                          controller.declineRequest(swap),
                                      onCancel: () =>
                                          controller.cancelRequest(swap),
                                      onChat: () => _openChatFromSwap(swap),
                                    ),
                                  )
                                  .toList(),
                            ),
                        ] else ...[
                          if (active.isEmpty)
                            _buildMessageCard(
                              icon: Icons.handshake_outlined,
                              title: 'No active swaps yet',
                              body:
                                  'Recommendations stay separate until both you and your partner accept a swap request.',
                              actionLabel: 'View Recommendations',
                              onAction: () => controller.setSection(0),
                            )
                          else
                            ResponsiveCardGrid(
                              children: active
                                  .map(
                                    (swap) => ActiveSwapCard(
                                      swap: swap,
                                      myUid: controller.myUid,
                                      onChat: () => _openChatFromSwap(swap),
                                    ),
                                  )
                                  .toList(),
                            ),
                          const SizedBox(height: 4),
                          OutlinedButton.icon(
                            onPressed: () => Get.toNamed(AppRoutes.swaps),
                            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                            label: const Text('Open Swap Management & History'),
                          ),
                        ],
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
      return Material(
        color: AppColors.scaffoldBackground,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: content,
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
            child: Row(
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
                        'Smart Matches',
                        style: TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: isCompact ? 20 : 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Complementary skill partners ranked for you',
                        style: TextStyle(
                          color: AppColors.paleLavender,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Get.toNamed(AppRoutes.swaps),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.champagneGold,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text(
                    'Swaps',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionSwitcher({
    required int recCount,
    required int requestCount,
    required int activeCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppDecorations.card(radius: 16),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'For You ($recCount)',
              selected: controller.activeSection.value == 0,
              onTap: () => controller.setSection(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Requests ($requestCount)',
              selected: controller.activeSection.value == 1,
              onTap: () => controller.setSection(1),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Active ($activeCount)',
              selected: controller.activeSection.value == 2,
              onTap: () => controller.setSection(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedFilterRow(int count) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$count ${count == 1 ? 'recommendation' : 'recommendations'}',
          style: const TextStyle(
            color: AppColors.darkPlum,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        FilterChip(
          label: const Text('Perfect Matches Only'),
          selected: controller.perfectMatchesOnly.value,
          showCheckmark: false,
          avatar: Icon(
            Icons.swap_horiz_rounded,
            size: 16,
            color: controller.perfectMatchesOnly.value
                ? AppColors.royalPlum
                : AppColors.mutedGrey,
          ),
          onSelected: controller.togglePerfectMatchesOnly,
        ),
      ],
    );
  }

  Widget _buildMessageCard({
    required IconData icon,
    required String title,
    required String body,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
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
            child: Icon(icon, size: 30, color: AppColors.royalPlum),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? AppColors.pureWhite : AppColors.mutedGrey,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
