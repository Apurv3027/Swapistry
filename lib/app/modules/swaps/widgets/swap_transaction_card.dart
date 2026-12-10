import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';

class SwapTransactionCard extends StatelessWidget {
  const SwapTransactionCard({
    super.key,
    required this.swap,
    required this.myUid,
    this.isSubmitting = false,
    this.onTapDetails,
    this.onChat,
    this.onRequestScheduleChat,
    this.onAccept,
    this.onReject,
    this.onCancel,
    this.onSchedule,
    this.onStart,
    this.onComplete,
    this.onDispute,
  });

  final SwapModel swap;
  final String myUid;
  final bool isSubmitting;
  final VoidCallback? onTapDetails;
  final VoidCallback? onChat;
  final VoidCallback? onRequestScheduleChat;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onCancel;
  final VoidCallback? onSchedule;
  final VoidCallback? onStart;
  final VoidCallback? onComplete;
  final VoidCallback? onDispute;

  @override
  Widget build(BuildContext context) {
    final partnerName = swap.partnerName(myUid);
    final partnerPhoto = swap.partnerPhotoUrl(myUid);
    final statusStyle = _StatusBadgeStyle.forSwap(swap);
    final userCompleted = swap.hasUserMarkedCompleted(myUid);
    final partnerCompleted = swap.hasPartnerMarkedCompleted(myUid);

    return InkWell(
      onTap: onTapDetails,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppDecorations.card(radius: 20, withShadow: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.paleLavender,
                  backgroundImage:
                      partnerPhoto.isNotEmpty ? NetworkImage(partnerPhoto) : null,
                  child: partnerPhoto.isEmpty
                      ? const Icon(
                          Icons.person_outline,
                          color: AppColors.royalPlum,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partnerName.isNotEmpty ? partnerName : 'Skill Partner',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        swap.statusMeaning,
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 12,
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
                    swap.statusLabel,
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              swap.canUserTeachInSwap(myUid)
                                  ? 'YOU OFFER'
                                  : 'YOUR ROLE',
                              style: const TextStyle(
                                color: AppColors.mutedGrey,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              swap.displayTeachLabel(myUid),
                              style: const TextStyle(
                                color: AppColors.darkPlum,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.swap_horiz_rounded,
                          color: AppColors.royalPlum,
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              swap.canUserLearnInSwap(myUid)
                                  ? 'YOU WANT'
                                  : 'PARTNER ROLE',
                              style: const TextStyle(
                                color: AppColors.mutedGrey,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              swap.displayLearnLabel(myUid),
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: AppColors.darkPlum,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 9),
                    child: Divider(height: 1, color: AppColors.warmBeige),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MetaPill(
                        icon: Icons.schedule_rounded,
                        label: swap.sessionDuration,
                      ),
                      _MetaPill(
                        icon: Icons.handshake_outlined,
                        label: swap.exchangeType,
                      ),
                      _MetaPill(
                        icon: Icons.devices_outlined,
                        label: swap.sessionMode,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (swap.scheduledAt != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    size: 16,
                    color: AppColors.royalPlum,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Session: ${_formatScheduled(swap.scheduledAt!)}'
                      '${swap.meetingNote.isNotEmpty ? ' · ${swap.meetingNote}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (swap.isConfirmedActive && (userCompleted || partnerCompleted)) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.sageGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.sageGreen.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: AppColors.sageGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        userCompleted
                            ? 'You marked completed · Waiting for $partnerName'
                            : '$partnerName marked completed · Confirm to finish swap',
                        style: const TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (swap.isDisputed && swap.disputeReason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Issue: ${swap.disputeReason}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (swap.message.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '"${swap.message}"',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.mutedGrey,
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _buildActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    if (swap.isIncomingFor(myUid)) {
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 42,
              child: OutlinedButton(
                onPressed: isSubmitting ? null : onReject,
                child: const Text('Reject'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 42,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : onAccept,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Accept Swap'),
              ),
            ),
          ),
        ],
      );
    }

    if (swap.isOutgoingFor(myUid)) {
      return Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.end,
        children: [
          if (onChat != null)
            TextButton.icon(
              onPressed: onChat,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
              label: const Text('Chat'),
            ),
          if (onCancel != null)
            TextButton.icon(
              onPressed: isSubmitting ? null : onCancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.close_rounded, size: 17),
              label: const Text('Cancel Request'),
            ),
        ],
      );
    }

    if (swap.isConfirmedActive) {
      final isTeacherInSwap = swap.canUserTeachInSwap(myUid);
      final canSchedule =
          isTeacherInSwap && (swap.isAccepted || swap.isScheduled);
      final canStart = isTeacherInSwap && (swap.isAccepted || swap.isScheduled);
      final userCompleted = swap.hasUserMarkedCompleted(myUid);

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canSchedule && onSchedule != null)
                OutlinedButton.icon(
                  onPressed: isSubmitting ? null : onSchedule,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.event_available_rounded, size: 16),
                  label: Text(swap.isScheduled ? 'Reschedule' : 'Schedule'),
                ),
              if (!isTeacherInSwap &&
                  (swap.isAccepted || swap.isScheduled) &&
                  (onRequestScheduleChat != null || onChat != null))
                OutlinedButton.icon(
                  onPressed:
                      isSubmitting ? null : (onRequestScheduleChat ?? onChat),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: Text(
                    swap.isScheduled
                        ? 'Message Teacher to Reschedule'
                        : 'Message Teacher to Schedule',
                  ),
                ),
              if (canStart && onStart != null)
                ElevatedButton.icon(
                  onPressed: isSubmitting ? null : onStart,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Start Session'),
                ),
              if (!userCompleted && onComplete != null)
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
              if (onChat != null)
                IconButton(
                  tooltip: 'Message Partner',
                  onPressed: onChat,
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 19,
                    color: AppColors.royalPlum,
                  ),
                ),
              if (onDispute != null)
                IconButton(
                  tooltip: 'Raise Issue',
                  onPressed: isSubmitting ? null : onDispute,
                  icon: const Icon(
                    Icons.flag_outlined,
                    size: 19,
                    color: AppColors.terracotta,
                  ),
                ),
              if (onCancel != null)
                IconButton(
                  tooltip: 'Cancel Swap',
                  onPressed: isSubmitting ? null : onCancel,
                  icon: const Icon(
                    Icons.cancel_outlined,
                    size: 19,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (onTapDetails != null)
          TextButton.icon(
            onPressed: onTapDetails,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 36),
            ),
            icon: const Icon(Icons.history_rounded, size: 17),
            label: const Text('Timeline'),
          ),
        if (onChat != null)
          OutlinedButton.icon(
            onPressed: onChat,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
            label: const Text('Chat'),
          ),
      ],
    );
  }

  String _formatScheduled(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $hh:$mm';
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmBeige),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.mutedPlum),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadgeStyle {
  const _StatusBadgeStyle({
    required this.background,
    required this.border,
    required this.text,
  });

  final Color background;
  final Color border;
  final Color text;

  static _StatusBadgeStyle forSwap(SwapModel swap) {
    switch (swap.normalizedStatus) {
      case SwapStatus.pending:
        return _StatusBadgeStyle(
          background: AppColors.champagneGold.withValues(alpha: 0.25),
          border: AppColors.champagneGold.withValues(alpha: 0.7),
          text: AppColors.darkPlum,
        );
      case SwapStatus.accepted:
      case SwapStatus.scheduled:
        return _StatusBadgeStyle(
          background: AppColors.paleLavender,
          border: AppColors.royalPlum.withValues(alpha: 0.35),
          text: AppColors.royalPlum,
        );
      case SwapStatus.inProgress:
        return _StatusBadgeStyle(
          background: AppColors.terracotta.withValues(alpha: 0.16),
          border: AppColors.terracotta.withValues(alpha: 0.5),
          text: AppColors.darkPlum,
        );
      case SwapStatus.completed:
        return _StatusBadgeStyle(
          background: AppColors.sageGreen.withValues(alpha: 0.18),
          border: AppColors.sageGreen.withValues(alpha: 0.5),
          text: AppColors.darkPlum,
        );
      case SwapStatus.disputed:
        return _StatusBadgeStyle(
          background: AppColors.error.withValues(alpha: 0.12),
          border: AppColors.error.withValues(alpha: 0.45),
          text: AppColors.error,
        );
      case SwapStatus.rejected:
      case SwapStatus.cancelled:
      default:
        return const _StatusBadgeStyle(
          background: AppColors.softIvory,
          border: AppColors.warmBeige,
          text: AppColors.mutedGrey,
        );
    }
  }
}
