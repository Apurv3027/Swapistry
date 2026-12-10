import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_snackbar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/session_model.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/responsive_layout.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../sessions/widgets/schedule_session_sheet.dart';
import '../controllers/swaps_controller.dart';
import '../widgets/swap_lifecycle_dialogs.dart';
import '../widgets/swap_transaction_card.dart';

class SwapsView extends GetView<SwapsController> {
  const SwapsView({super.key});

  void _openChat(SwapModel swap) {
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

  void _openScheduleChatWithDraft(SwapModel swap) {
    final myUid = controller.myUid;
    final chatList = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put<ChatListController>(ChatListController());
    chatList.openChatByUid(
      partnerUid: swap.partnerUid(myUid),
      fallbackName: swap.partnerName(myUid),
      fallbackPhotoUrl: swap.partnerPhotoUrl(myUid),
      initialDraft: swap.scheduleRequestDraftMessage(myUid),
    );
  }

  Future<void> _handleSchedule(BuildContext context, SwapModel swap) async {
    final uid = controller.myUid;
    if (!swap.canUserTeachInSwap(uid)) {
      AppSnackbar.info(
        'Teacher Schedules Session',
        'Message ${swap.partnerName(uid)} to request or reschedule a session time.',
      );
      return;
    }
    final sessionRepo = Get.isRegistered<SessionRepository>()
        ? Get.find<SessionRepository>()
        : Get.put<SessionRepository>(SessionRepository(), permanent: false);

    final result = await showScheduleSessionSheet(
      context,
      myUid: uid,
      availableSwaps: [swap],
      existingSessions: const [],
      initialSwap: swap,
      onOpenGoogleMeetCreator: () async {
        final uri = Uri.parse(GoogleMeetHelper.newMeetUrl);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
    );
    if (result == null) return;

    try {
      await sessionRepo.scheduleSession(
        swap: result.swap,
        actorUid: uid,
        teacherUid: result.teacherUid,
        learnerUid: result.learnerUid,
        skillName: result.skillName,
        durationMinutes: result.durationMinutes,
        startTime: result.startTime,
        mode: result.mode,
        meetingLink: result.meetingLink,
        locationNote: result.locationNote,
        reminderMinutesBefore: result.reminderMinutesBefore,
      );
      AppSnackbar.success(
        'Session Scheduled',
        '${result.skillName} on ${SessionModel.formatFullDate(result.startTime)} · ${SessionModel.formatTime(result.startTime)}',
      );
    } catch (e) {
      AppSnackbar.error(
        'Schedule Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _handleComplete(BuildContext context, SwapModel swap) async {
    final partnerName = swap.partnerName(controller.myUid);
    final willFinish = swap.hasPartnerMarkedCompleted(controller.myUid);
    final confirmed = await showConfirmSwapActionDialog(
      context,
      title: 'Mark Swap Completed?',
      message: willFinish
          ? '$partnerName already confirmed completion. Marking completed will finalize this swap.'
          : 'Confirm that your side of the skill swap is finished. Once $partnerName also confirms, the swap moves to Completed.',
      confirmLabel: 'Mark Completed',
    );
    if (!confirmed) return;
    await controller.completeSwap(swap);
  }

  Future<void> _handleReject(BuildContext context, SwapModel swap) async {
    final partnerName = swap.partnerName(controller.myUid);
    final confirmed = await showConfirmSwapActionDialog(
      context,
      title: 'Reject Swap Request?',
      message: 'Decline this swap request from $partnerName?',
      confirmLabel: 'Reject Request',
      destructive: true,
    );
    if (!confirmed) return;
    await controller.rejectRequest(swap);
  }

  Future<void> _handleCancel(BuildContext context, SwapModel swap) async {
    final partnerName = swap.partnerName(controller.myUid);
    final confirmed = await showConfirmSwapActionDialog(
      context,
      title: 'Cancel Swap?',
      message:
          'Cancel this swap with $partnerName? It will be archived in your Swap History.',
      confirmLabel: 'Cancel Swap',
      destructive: true,
    );
    if (!confirmed) return;
    await controller.cancelSwap(swap);
  }

  Future<void> _handleDispute(BuildContext context, SwapModel swap) async {
    final reason = await showDisputeSwapDialog(
      context,
      partnerName: swap.partnerName(controller.myUid),
    );
    if (reason == null || reason.isEmpty) return;
    await controller.disputeSwap(swap, reason: reason);
  }

  void _openDetails(BuildContext context, SwapModel swap) {
    final uid = controller.myUid;
    final canScheduleOrStart = swap.isConfirmedActive &&
        (swap.isAccepted || swap.isScheduled) &&
        swap.canUserTeachInSwap(uid);
    final canAskTeacherToSchedule = swap.isConfirmedActive &&
        (swap.isAccepted || swap.isScheduled) &&
        !swap.canUserTeachInSwap(uid);
    final canComplete = swap.isConfirmedActive && !swap.hasUserMarkedCompleted(uid);

    showSwapDetailsSheet(
      context,
      swap: swap,
      myUid: uid,
      onChat: () => _openChat(swap),
      onRequestScheduleChat: canAskTeacherToSchedule
          ? () => _openScheduleChatWithDraft(swap)
          : null,
      onAccept:
          swap.isIncomingFor(uid) ? () => controller.acceptRequest(swap) : null,
      onReject:
          swap.isIncomingFor(uid) ? () => _handleReject(context, swap) : null,
      onSchedule: canScheduleOrStart ? () => _handleSchedule(context, swap) : null,
      onStart: canScheduleOrStart ? () => controller.startSession(swap) : null,
      onComplete: canComplete ? () => _handleComplete(context, swap) : null,
      onDispute:
          swap.isConfirmedActive ? () => _handleDispute(context, swap) : null,
      onCancel: (swap.isOutgoingFor(uid) || swap.isConfirmedActive)
          ? () => _handleCancel(context, swap)
          : null,
    );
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
            _buildHeader(context, horizontalPad: horizontalPad, isCompact: isCompact),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.royalPlum),
                  );
                }

                final tab = controller.activeTab.value;
                final activeList = controller.filteredActiveSwaps;
                final pendingList = controller.filteredPendingRequests;
                final historyList = controller.filteredHistorySwaps;

                final currentItems = tab == 0
                    ? activeList
                    : tab == 1
                        ? pendingList
                        : historyList;

                return RefreshIndicator(
                  onRefresh: controller.refreshSwaps,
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
                        tabletMax: 880,
                        desktopMax: 1080,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildStatsStrip(),
                          const SizedBox(height: 14),
                          _buildSearchBar(),
                          const SizedBox(height: 14),
                          _buildTabBar(
                            activeCount: controller.activeCount,
                            pendingCount: controller.pendingCount,
                            historyCount: controller.historyCount,
                          ),
                          if (tab == 2) ...[
                            const SizedBox(height: 12),
                            _buildHistoryFilterChips(),
                          ],
                          const SizedBox(height: 14),
                          if (controller.errorMessage.value.isNotEmpty &&
                              controller.allSwaps.isEmpty)
                            _buildEmptyCard(
                              icon: Icons.lock_outline_rounded,
                              title: 'Unable to Load Swaps',
                              body: controller.errorMessage.value,
                            )
                          else if (currentItems.isEmpty)
                            _buildEmptyCard(
                              icon: tab == 0
                                  ? Icons.handshake_outlined
                                  : tab == 1
                                      ? Icons.mark_email_read_outlined
                                      : Icons.history_rounded,
                              title: tab == 0
                                  ? 'No active swaps'
                                  : tab == 1
                                      ? 'No pending requests'
                                      : 'No swap history yet',
                              body: tab == 0
                                  ? 'Accepted, Scheduled, and In Progress skill swaps appear here.'
                                  : tab == 1
                                      ? 'Incoming and outgoing swap requests appear here.'
                                      : 'Completed, Rejected, Cancelled, and Disputed swaps are recorded here.',
                            )
                          else
                            ResponsiveCardGrid(
                              children: currentItems
                                  .map(
                                    (swap) => SwapTransactionCard(
                                      swap: swap,
                                      myUid: controller.myUid,
                                      isSubmitting:
                                          controller.isSubmitting.value,
                                      onTapDetails: () =>
                                          _openDetails(context, swap),
                                      onChat: () => _openChat(swap),
                                      onRequestScheduleChat:
                                          swap.isConfirmedActive &&
                                                  (swap.isAccepted ||
                                                      swap.isScheduled) &&
                                                  !swap.canUserTeachInSwap(
                                                    controller.myUid,
                                                  )
                                              ? () => _openScheduleChatWithDraft(
                                                    swap,
                                                  )
                                              : null,
                                      onAccept:
                                          swap.isIncomingFor(controller.myUid)
                                              ? () => controller.acceptRequest(
                                                    swap,
                                                  )
                                              : null,
                                      onReject:
                                          swap.isIncomingFor(controller.myUid)
                                              ? () => _handleReject(
                                                    context,
                                                    swap,
                                                  )
                                              : null,
                                      onSchedule: swap.isConfirmedActive &&
                                              (swap.isAccepted ||
                                                  swap.isScheduled) &&
                                              swap.canUserTeachInSwap(
                                                controller.myUid,
                                              )
                                          ? () =>
                                              _handleSchedule(context, swap)
                                          : null,
                                      onStart: swap.isConfirmedActive &&
                                              (swap.isAccepted ||
                                                  swap.isScheduled) &&
                                              swap.canUserTeachInSwap(
                                                controller.myUid,
                                              )
                                          ? () => controller.startSession(swap)
                                          : null,
                                      onComplete: swap.isConfirmedActive &&
                                              !swap.hasUserMarkedCompleted(
                                                controller.myUid,
                                              )
                                          ? () =>
                                              _handleComplete(context, swap)
                                          : null,
                                      onDispute: swap.isConfirmedActive
                                          ? () => _handleDispute(context, swap)
                                          : null,
                                      onCancel: (swap.isOutgoingFor(
                                                controller.myUid,
                                              ) ||
                                              swap.isConfirmedActive)
                                          ? () => _handleCancel(context, swap)
                                          : null,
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
      ),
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
            tabletMax: 880,
            desktopMax: 1080,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              8,
              horizontalPad,
              14,
            ),
            child: Row(
              children: [
                if (Navigator.of(context).canPop()) ...[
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
                        'Swap Management',
                        style: TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: isCompact ? 19.5 : 21.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Track requests, sessions, and swap history',
                        style: TextStyle(
                          color: AppColors.paleLavender,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Session Calendar',
                  onPressed: () => Get.toNamed(AppRoutes.sessions),
                  icon: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColors.champagneGold,
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh Swaps',
                  onPressed: controller.refreshSwaps,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.champagneGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsStrip() {
    return ResponsiveSummaryStrip(
      children: [
        _SummaryPill(
          label: 'Active',
          value: '${controller.activeCount}',
          accent: AppColors.royalPlum,
        ),
        _SummaryPill(
          label: 'Pending',
          value: '${controller.pendingCount}',
          accent: AppColors.terracotta,
        ),
        _SummaryPill(
          label: 'Completed',
          value: '${controller.completedCount}',
          accent: AppColors.sageGreen,
        ),
        _SummaryPill(
          label: 'History',
          value: '${controller.historyCount}',
          accent: AppColors.mutedPlum,
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: AppDecorations.card(radius: 16),
      child: TextField(
        onChanged: controller.setSearchQuery,
        style: const TextStyle(color: AppColors.darkPlum, fontSize: 14),
        decoration: const InputDecoration(
          hintText: 'Search swaps by skill, partner, or status...',
          hintStyle: TextStyle(color: AppColors.mutedGrey, fontSize: 13.5),
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.mutedGrey),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildTabBar({
    required int activeCount,
    required int pendingCount,
    required int historyCount,
  }) {
    final selected = controller.activeTab.value;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppDecorations.card(radius: 16),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Active ($activeCount)',
              selected: selected == 0,
              onTap: () => controller.setTab(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Requests ($pendingCount)',
              selected: selected == 1,
              onTap: () => controller.setTab(1),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'History ($historyCount)',
              selected: selected == 2,
              onTap: () => controller.setTab(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryFilterChips() {
    const filters = [
      ('all', 'All'),
      (SwapStatus.completed, 'Completed'),
      (SwapStatus.rejected, 'Rejected'),
      (SwapStatus.cancelled, 'Cancelled'),
      (SwapStatus.disputed, 'Disputed'),
    ];
    final current = controller.historyFilter.value;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((item) {
          final isSelected = current == item.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$2),
              selected: isSelected,
              selectedColor: AppColors.paleLavender,
              labelStyle: TextStyle(
                color: isSelected ? AppColors.darkPlum : AppColors.mutedGrey,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: isSelected ? AppColors.royalPlum : AppColors.warmBeige,
              ),
              onSelected: (_) => controller.setHistoryFilter(item.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.card(radius: 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.paleLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: AppColors.royalPlum),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 16,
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
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: AppDecorations.card(radius: 16),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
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
