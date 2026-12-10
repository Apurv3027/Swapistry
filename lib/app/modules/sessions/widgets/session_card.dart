import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_snackbar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/session_model.dart';

class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.myUid,
    this.isSubmitting = false,
    this.onJoinMeet,
    this.onStart,
    this.onReschedule,
    this.onRequestReschedule,
    this.onCancel,
    this.onComplete,
    this.onChangeReminder,
    this.onSendReminder,
  });

  final SessionModel session;
  final String myUid;
  final bool isSubmitting;
  final VoidCallback? onJoinMeet;
  final VoidCallback? onStart;
  final VoidCallback? onReschedule;
  final VoidCallback? onRequestReschedule;
  final VoidCallback? onCancel;
  final VoidCallback? onComplete;
  final ValueChanged<int>? onChangeReminder;
  final VoidCallback? onSendReminder;

  @override
  Widget build(BuildContext context) {
    final statusStyle = _SessionBadgeStyle.forSession(session);
    final isTeacher = session.teacherUid == myUid;
    final hasMeetLink =
        session.isOnline && session.meetingLink.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 20, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.paleLavender,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  session.isOnline
                      ? Icons.videocam_outlined
                      : Icons.location_on_outlined,
                  color: AppColors.royalPlum,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.skillName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${session.roleLabelFor(myUid)} · ${session.durationLabel}',
                      style: const TextStyle(
                        color: AppColors.mutedGrey,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusStyle.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: statusStyle.border),
                ),
                child: Text(
                  session.isRescheduled
                      ? 'Rescheduled'
                      : session.statusLabel,
                  style: TextStyle(
                    color: statusStyle.text,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.softIvory,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warmBeige),
            ),
            child: Column(
              children: [
                _DetailRow(label: 'Teacher', value: session.teacherName),
                const SizedBox(height: 6),
                _DetailRow(label: 'Learner', value: session.learnerName),
                const SizedBox(height: 6),
                _DetailRow(label: 'Skill', value: session.skillName),
                const SizedBox(height: 6),
                _DetailRow(label: 'Date', value: session.formattedDate),
                const SizedBox(height: 6),
                _DetailRow(label: 'Time', value: session.formattedTimeRange),
                const SizedBox(height: 6),
                _DetailRow(label: 'Mode', value: session.mode),
                const SizedBox(height: 6),
                _DetailRow(label: 'Status', value: session.statusLabel),
                if (session.isScheduled) ...[
                  const SizedBox(height: 6),
                  _DetailRow(
                    label: 'Reminder',
                    value: session.reminderLabel,
                  ),
                ],
              ],
            ),
          ),
          if (hasMeetLink) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.paleLavender.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.royalPlum.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.video_call_rounded,
                        size: 18,
                        color: AppColors.royalPlum,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          session.meetingLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy Meeting Link',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: session.meetingLink),
                          );
                          AppSnackbar.info(
                            'Link Copied',
                            'Google Meet link copied to clipboard.',
                          );
                        },
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: AppColors.royalPlum,
                        ),
                      ),
                    ],
                  ),
                  if (session.isOngoing && onJoinMeet != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton.icon(
                        onPressed: onJoinMeet,
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Join Google Meet'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else if (session.locationNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.softIvory,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warmBeige),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: AppColors.terracotta,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.locationNote,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (session.isCancelled && session.cancelReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Cancel reason: ${session.cancelReason}',
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (session.isOngoing) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (isTeacher && session.isScheduled && onStart != null)
                      ElevatedButton.icon(
                        onPressed: isSubmitting ? null : onStart,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Start Session'),
                      ),
                    if (isTeacher &&
                        session.isScheduled &&
                        onReschedule != null)
                      OutlinedButton.icon(
                        onPressed: isSubmitting ? null : onReschedule,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                        label: const Text('Reschedule'),
                      ),
                    if (!isTeacher &&
                        session.isScheduled &&
                        onRequestReschedule != null)
                      OutlinedButton.icon(
                        onPressed: isSubmitting ? null : onRequestReschedule,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                        ),
                        label: const Text('Message Teacher to Reschedule'),
                      ),
                    if (onComplete != null)
                      ElevatedButton.icon(
                        onPressed: isSubmitting ? null : onComplete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.sageGreen,
                          foregroundColor: AppColors.pureWhite,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.task_alt_rounded, size: 16),
                        label: const Text('Complete'),
                      ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onChangeReminder != null)
                      PopupMenuButton<int>(
                        tooltip: 'Set Reminder',
                        color: AppColors.pureWhite,
                        onSelected: isSubmitting ? null : onChangeReminder,
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 20,
                          color: AppColors.royalPlum,
                        ),
                        itemBuilder: (_) => SessionReminderOptions.values
                            .map(
                              (mins) => PopupMenuItem<int>(
                                value: mins,
                                child: Row(
                                  children: [
                                    Icon(
                                      session.reminderMinutesBefore == mins
                                          ? Icons.check_circle_rounded
                                          : Icons.notifications_none_rounded,
                                      size: 17,
                                      color:
                                          session.reminderMinutesBefore == mins
                                              ? AppColors.royalPlum
                                              : AppColors.mutedGrey,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      SessionReminderOptions.labelForMinutes(
                                        mins,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    if (onSendReminder != null)
                      IconButton(
                        tooltip: 'Remind Partner Now',
                        onPressed: isSubmitting ? null : onSendReminder,
                        icon: const Icon(
                          Icons.send_time_extension_outlined,
                          size: 20,
                          color: AppColors.mutedPlum,
                        ),
                      ),
                    if (onCancel != null)
                      IconButton(
                        tooltip: 'Cancel Session',
                        onPressed: isSubmitting ? null : onCancel,
                        icon: const Icon(
                          Icons.cancel_outlined,
                          size: 20,
                          color: AppColors.error,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isNotEmpty ? value : 'Not set',
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SessionBadgeStyle {
  const _SessionBadgeStyle({
    required this.background,
    required this.border,
    required this.text,
  });

  final Color background;
  final Color border;
  final Color text;

  static _SessionBadgeStyle forSession(SessionModel session) {
    if (session.isCompleted) {
      return _SessionBadgeStyle(
        background: AppColors.sageGreen.withValues(alpha: 0.18),
        border: AppColors.sageGreen.withValues(alpha: 0.5),
        text: AppColors.darkPlum,
      );
    }
    if (session.isCancelled) {
      return _SessionBadgeStyle(
        background: AppColors.error.withValues(alpha: 0.1),
        border: AppColors.error.withValues(alpha: 0.35),
        text: AppColors.error,
      );
    }
    if (session.isInProgress) {
      return _SessionBadgeStyle(
        background: AppColors.terracotta.withValues(alpha: 0.16),
        border: AppColors.terracotta.withValues(alpha: 0.5),
        text: AppColors.darkPlum,
      );
    }
    if (session.isRescheduled) {
      return _SessionBadgeStyle(
        background: AppColors.champagneGold.withValues(alpha: 0.25),
        border: AppColors.champagneGold.withValues(alpha: 0.7),
        text: AppColors.darkPlum,
      );
    }
    return _SessionBadgeStyle(
      background: AppColors.paleLavender,
      border: AppColors.royalPlum.withValues(alpha: 0.35),
      text: AppColors.royalPlum,
    );
  }
}
