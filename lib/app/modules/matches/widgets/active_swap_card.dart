import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';

class ActiveSwapCard extends StatelessWidget {
  const ActiveSwapCard({
    super.key,
    required this.swap,
    required this.myUid,
    this.isSubmitting = false,
    this.onAccept,
    this.onDecline,
    this.onCancel,
    this.onChat,
  });

  final SwapModel swap;
  final String myUid;
  final bool isSubmitting;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onCancel;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final isIncoming = swap.isIncomingFor(myUid);
    final isOutgoing = swap.isOutgoingFor(myUid);
    final isActive = swap.isConfirmedActive;

    final partnerName = swap.partnerName(myUid);
    final partnerPhoto = swap.partnerPhotoUrl(myUid);

    return Container(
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
                      partnerName.isNotEmpty ? partnerName : 'Swap Partner',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isActive
                          ? '${swap.statusLabel} · ${swap.sessionDuration}'
                          : isIncoming
                              ? 'Incoming Request · ${swap.sessionDuration}'
                              : 'Sent Request · ${swap.sessionDuration}',
                      style: TextStyle(
                        color: isActive
                            ? AppColors.sageGreen
                            : isIncoming
                                ? AppColors.royalPlum
                                : AppColors.mutedGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.sageGreen.withValues(alpha: 0.16)
                      : AppColors.champagneGold.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${swap.matchScore.round()}% Match',
                  style: const TextStyle(
                    color: AppColors.darkPlum,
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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        swap.canUserTeachInSwap(myUid)
                            ? 'You Teach'
                            : 'Your Role',
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                            ? 'You Learn'
                            : 'Partner Role',
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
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
          ),
          if (swap.message.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '"${swap.message}"',
              style: const TextStyle(
                color: AppColors.mutedGrey,
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (isIncoming) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: isSubmitting ? null : onDecline,
                      child: const Text('Decline'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: isSubmitting ? null : onAccept,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Accept Swap'),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (isOutgoing) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onChat != null)
                  TextButton.icon(
                    onPressed: onChat,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                    label: const Text('Chat'),
                  ),
                TextButton.icon(
                  onPressed: isSubmitting ? null : onCancel,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Cancel Request'),
                ),
              ],
            ),
          ] else if (isActive && onChat != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onChat,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: const Text('Message Partner'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
