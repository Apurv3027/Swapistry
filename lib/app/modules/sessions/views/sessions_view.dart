import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_snackbar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/session_model.dart';
import '../../../data/models/swap_model.dart';
import '../../../widgets/responsive_layout.dart';
import '../controllers/sessions_controller.dart';
import '../widgets/schedule_session_sheet.dart';
import '../widgets/session_calendar_widget.dart';
import '../widgets/session_card.dart';

class SessionsView extends GetView<SessionsController> {
  const SessionsView({super.key});

  Future<void> _openScheduleSheet(
    BuildContext context, {
    SwapModel? initialSwap,
    SessionModel? editingSession,
  }) async {
    final swaps = controller.schedulableSwaps;
    if (editingSession == null && swaps.isEmpty) {
      AppSnackbar.info(
        'No Accepted Swaps Yet',
        'Accept a skill swap request first before scheduling a session.',
      );
      return;
    }

    final result = await showScheduleSessionSheet(
      context,
      myUid: controller.myUid,
      availableSwaps: swaps.isNotEmpty
          ? swaps
          : [?initialSwap],
      existingSessions: controller.allSessions.toList(),
      initialSwap: initialSwap,
      editingSession: editingSession,
      availabilityLookup: controller.availabilityForSwapTeacher,
      onOpenGoogleMeetCreator: () =>
          controller.launchExternalUrl(GoogleMeetHelper.newMeetUrl),
    );
    if (result == null) return;

    if (editingSession != null) {
      await controller.rescheduleSession(
        session: editingSession,
        durationMinutes: result.durationMinutes,
        startTime: result.startTime,
        mode: result.mode,
        meetingLink: result.meetingLink,
        locationNote: result.locationNote,
        reminderMinutesBefore: result.reminderMinutesBefore,
      );
    } else {
      await controller.scheduleNewSession(
        swap: result.swap,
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
    }
  }

  Future<void> _handleCancelSession(
    BuildContext context,
    SessionModel session,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancel Scheduled Session?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cancel ${session.skillName} with ${session.partnerName(controller.myUid)} on ${session.formattedDate}?',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 2,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Reason (Optional)',
                  hintText: 'Schedule conflict, need another time...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.pureWhite,
            ),
            child: const Text('Cancel Session'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;
    await controller.cancelSession(session, reason: reason);
  }

  Future<void> _handleCompleteSession(
    BuildContext context,
    SessionModel session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Mark Session Completed?'),
        content: Text(
          'Confirm that your ${session.skillName} session with ${session.partnerName(controller.myUid)} finished.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.sageGreen,
              foregroundColor: AppColors.pureWhite,
            ),
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.completeSession(session);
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
        floatingActionButton: Obx(() {
          if (controller.schedulableSwaps.isEmpty) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            onPressed: () => _openScheduleSheet(context),
            icon: const Icon(Icons.event_available_rounded),
            label: const Text('Schedule Session'),
          );
        }),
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

                final tab = controller.activeViewTab.value;
                final selectedDaySessions =
                    controller.sessionsForDate(controller.selectedDate.value);
                final upcoming = controller.upcomingSessions;
                final history = controller.historySessions;

                return RefreshIndicator(
                  onRefresh: controller.refreshSessions,
                  color: AppColors.royalPlum,
                  backgroundColor: AppColors.pureWhite,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      16,
                      horizontalPad,
                      90,
                    ),
                    child: ResponsiveCenter(
                      maxWidth: ResponsiveBreakpoints.contentMaxWidth(
                        screenWidth,
                        phoneMax: 620,
                        tabletMax: 880,
                        desktopMax: 1120,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildStatsStrip(),
                          const SizedBox(height: 14),
                          _buildTabBar(
                            upcomingCount: upcoming.length,
                            historyCount: history.length,
                          ),
                          const SizedBox(height: 14),
                          if (controller.errorMessage.value.isNotEmpty &&
                              controller.allSessions.isEmpty)
                            _buildEmptyCard(
                              icon: Icons.lock_outline_rounded,
                              title: 'Permissions Required',
                              body: controller.errorMessage.value,
                            )
                          else if (tab == 0) ...[
                            if (screenWidth >= 840)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: SessionCalendarWidget(
                                      displayedMonth:
                                          controller.selectedMonth.value,
                                      selectedDate:
                                          controller.selectedDate.value,
                                      sessions: controller.allSessions.toList(),
                                      onSelectDate: controller.selectDate,
                                      onPreviousMonth: () =>
                                          controller.changeMonth(-1),
                                      onNextMonth: () =>
                                          controller.changeMonth(1),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _buildSelectedDayHeader(context),
                                        const SizedBox(height: 8),
                                        if (selectedDaySessions.isEmpty)
                                          _buildEmptyCard(
                                            icon: Icons.calendar_today_outlined,
                                            title: 'No sessions on this date',
                                            body: controller
                                                    .schedulableSwaps.isNotEmpty
                                                ? 'Tap Schedule Session to book a slot with an accepted swap partner.'
                                                : 'Accepted teachers schedule sessions and set meeting links here. Message your teacher in Chat to request a time.',
                                          )
                                        else
                                          ...selectedDaySessions.map(
                                            (s) => Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 14,
                                              ),
                                              child: _buildSessionCard(
                                                context,
                                                s,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              SessionCalendarWidget(
                                displayedMonth: controller.selectedMonth.value,
                                selectedDate: controller.selectedDate.value,
                                sessions: controller.allSessions.toList(),
                                onSelectDate: controller.selectDate,
                                onPreviousMonth: () =>
                                    controller.changeMonth(-1),
                                onNextMonth: () => controller.changeMonth(1),
                              ),
                              const SizedBox(height: 16),
                              _buildSelectedDayHeader(context),
                              const SizedBox(height: 8),
                              if (selectedDaySessions.isEmpty)
                                _buildEmptyCard(
                                  icon: Icons.calendar_today_outlined,
                                  title: 'No sessions on this date',
                                  body: controller.schedulableSwaps.isNotEmpty
                                      ? 'Tap Schedule Session to book a slot with an accepted swap partner.'
                                      : 'Accepted teachers schedule sessions and set meeting links here. Message your teacher in Chat to request a time.',
                                )
                              else
                                ...selectedDaySessions.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _buildSessionCard(context, s),
                                  ),
                                ),
                            ],
                          ] else if (tab == 1) ...[
                            if (upcoming.isEmpty)
                              _buildEmptyCard(
                                icon: Icons.event_available_outlined,
                                title: 'No upcoming sessions',
                                body: controller.schedulableSwaps.isNotEmpty
                                    ? 'Schedule a session with one of your accepted swap partners.'
                                    : 'Accepted swaps appear here once you book a date and time.',
                              )
                            else
                              ResponsiveCardGrid(
                                children: upcoming
                                    .map((s) => _buildSessionCard(context, s))
                                    .toList(),
                              ),
                          ] else ...[
                            if (history.isEmpty)
                              _buildEmptyCard(
                                icon: Icons.history_rounded,
                                title: 'No past sessions yet',
                                body:
                                    'Completed and cancelled skill exchange sessions are recorded here.',
                              )
                            else
                              ResponsiveCardGrid(
                                children: history
                                    .map((s) => _buildSessionCard(context, s))
                                    .toList(),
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
      ),
    );
  }

  Future<void> _handleRequestReschedule(
    BuildContext context,
    SessionModel session,
  ) async {
    final noteController = TextEditingController(
      text:
          'Hi ${session.teacherName}, could we please reschedule our ${session.skillName} session (${session.formattedDate}, ${session.formattedTimeRange})?',
    );
    final action = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Message Teacher to Reschedule'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Only the teacher can update the session schedule. Send a message with your preferred timing.',
                style: TextStyle(color: AppColors.mutedGrey, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Message to Teacher',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogCtx).pop('chat_only'),
            child: const Text('Open Chat'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop('send_and_chat'),
            child: const Text('Send & Open Chat'),
          ),
        ],
      ),
    );
    final messageText = noteController.text.trim();
    noteController.dispose();
    if (action == null) return;
    await controller.requestRescheduleViaChat(
      session,
      note: action == 'send_and_chat' ? messageText : '',
    );
  }

  Widget _buildSessionCard(BuildContext context, SessionModel session) {
    final isTeacher = session.teacherUid == controller.myUid;
    return SessionCard(
      session: session,
      myUid: controller.myUid,
      isSubmitting: controller.isSubmitting.value,
      onJoinMeet: session.isOnline && session.meetingLink.isNotEmpty
          ? () => controller.launchExternalUrl(session.meetingLink)
          : null,
      onStart: isTeacher && session.isScheduled
          ? () => controller.startSession(session)
          : null,
      onReschedule: isTeacher && session.isScheduled
          ? () {
              final matchingSwap = controller.userSwaps.firstWhereOrNull(
                (sw) => sw.id == session.swapId,
              );
              _openScheduleSheet(
                context,
                initialSwap: matchingSwap,
                editingSession: session,
              );
            }
          : null,
      onRequestReschedule: !isTeacher && session.isScheduled
          ? () => _handleRequestReschedule(context, session)
          : null,
      onComplete: session.isOngoing
          ? () => _handleCompleteSession(context, session)
          : null,
      onCancel: session.isOngoing
          ? () => _handleCancelSession(context, session)
          : null,
      onChangeReminder: session.isOngoing
          ? (mins) => controller.updateReminder(
                session,
                reminderMinutesBefore: mins,
              )
          : null,
      onSendReminder: session.isOngoing
          ? () => controller.sendPartnerReminder(session)
          : null,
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
            desktopMax: 1120,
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
                        'Session Scheduling',
                        style: TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: isCompact ? 19.5 : 21.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Calendar, slots, Google Meet & reminders',
                        style: TextStyle(
                          color: AppColors.paleLavender,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh Sessions',
                  onPressed: controller.refreshSessions,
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

  Widget _buildSelectedDayHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Sessions on ${SessionModel.formatFullDate(controller.selectedDate.value)}',
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (controller.schedulableSwaps.isNotEmpty)
          TextButton.icon(
            onPressed: () => _openScheduleSheet(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add'),
          ),
      ],
    );
  }

  Widget _buildStatsStrip() {
    return ResponsiveSummaryStrip(
      children: [
        _StatPill(
          label: 'Upcoming',
          value: '${controller.upcomingSessions.length}',
          accent: AppColors.royalPlum,
        ),
        _StatPill(
          label: 'Today',
          value: '${controller.scheduledTodayCount}',
          accent: AppColors.terracotta,
        ),
        _StatPill(
          label: 'Completed',
          value: '${controller.completedCount}',
          accent: AppColors.sageGreen,
        ),
        _StatPill(
          label: 'Cancelled',
          value: '${controller.cancelledCount}',
          accent: AppColors.mutedGrey,
        ),
      ],
    );
  }

  Widget _buildTabBar({
    required int upcomingCount,
    required int historyCount,
  }) {
    final selected = controller.activeViewTab.value;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppDecorations.card(radius: 16),
      child: Row(
        children: [
          Expanded(
            child: _SegmentTab(
              label: 'Calendar',
              selected: selected == 0,
              onTap: () => controller.setViewTab(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentTab(
              label: 'Upcoming ($upcomingCount)',
              selected: selected == 1,
              onTap: () => controller.setViewTab(1),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentTab(
              label: 'History ($historyCount)',
              selected: selected == 2,
              onTap: () => controller.setViewTab(2),
            ),
          ),
        ],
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

class _StatPill extends StatelessWidget {
  const _StatPill({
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

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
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
