import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/swap_model.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.myUid,
    this.linkedSwap,
    this.isSwapBusy = false,
    this.onAcceptSwap,
    this.onDeclineSwap,
    this.onCancelSwap,
  });

  final ChatMessageModel message;
  final String myUid;
  final SwapModel? linkedSwap;
  final bool isSwapBusy;
  final VoidCallback? onAcceptSwap;
  final VoidCallback? onDeclineSwap;
  final VoidCallback? onCancelSwap;

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine(myUid);

    if (message.isSwapRequest) {
      return _buildSwapRequestCard(context, isMine: isMine);
    }

    final bubbleColor = isMine ? AppColors.royalPlum : AppColors.pureWhite;
    final textColor = isMine ? AppColors.pureWhite : AppColors.darkPlum;
    final metaColor = isMine
        ? AppColors.paleLavender
        : AppColors.mutedGrey;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final maxBubbleWidth = (available * 0.78).clamp(180.0, 520.0);
        final imageWidth = math.min(220.0, (maxBubbleWidth - 16).clamp(120.0, 220.0));

        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                message.isImage ? 6 : 14,
                message.isImage ? 6 : 10,
                message.isImage ? 6 : 14,
                8,
              ),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMine ? 18 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 18),
                ),
                border: isMine ? null : Border.all(color: AppColors.warmBeige),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A321B3B),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.isImage) ...[
                    GestureDetector(
                      onTap: () => _openFullImage(context, message.imageUrl),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.network(
                          message.imageUrl,
                          width: imageWidth,
                          height: 180,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              width: imageWidth,
                              height: 180,
                              color:
                                  AppColors.paleLavender.withValues(alpha: 0.4),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.royalPlum,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, _, _) => Container(
                            width: imageWidth,
                            height: 140,
                            color: AppColors.softIvory,
                            child: const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: AppColors.mutedGrey,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (message.text.isNotEmpty) const SizedBox(height: 8),
                  ],
              if (message.text.isNotEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: message.isImage ? 6 : 0,
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14.5,
                      height: 1.38,
                    ),
                  ),
                ),
              const SizedBox(height: 5),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: message.isImage ? 6 : 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(message.createdAt),
                      style: TextStyle(
                        color: metaColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 4),
                      Icon(
                        message.isRead
                            ? Icons.done_all_rounded
                            : Icons.done_rounded,
                        size: 14,
                        color: message.isRead
                            ? AppColors.champagneGold
                            : AppColors.paleLavender,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildSwapRequestCard(BuildContext context, {required bool isMine}) {
    final swap = linkedSwap;
    final offerSkill = swap?.requesterOffersSkill ?? message.swapOfferSkill;
    final requestSkill = swap?.recipientOffersSkill ?? message.swapRequestSkill;

    final isConfirmed = swap?.isConfirmedActive ?? false;
    final isIncoming = swap?.isIncomingFor(myUid) ?? (!isMine && swap == null);
    final isOutgoingPending =
        swap?.isOutgoingFor(myUid) ?? (isMine && swap == null);
    final isCompleted = swap?.isCompleted ?? false;
    final isDeclined = swap?.isRejected ?? false;
    final isCancelled = swap?.isCancelled ?? false;
    final isDisputed = swap?.isDisputed ?? false;

    final statusLabel = isCompleted
        ? 'Swap Completed'
        : isDisputed
            ? 'Swap Disputed'
            : isConfirmed
                ? 'Swap ${swap!.statusLabel} · Active'
                : isDeclined
                    ? 'Swap Rejected'
                    : isCancelled
                        ? 'Swap Cancelled'
                        : isIncoming
                            ? 'Swap Proposal · Action Required'
                            : 'Swap Proposal · Waiting Acceptance';

    final statusColor = (isConfirmed || isCompleted)
        ? AppColors.sageGreen
        : isDisputed
            ? AppColors.error
            : (isDeclined || isCancelled)
                ? AppColors.mutedGrey
                : AppColors.royalPlum;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(radius: 18, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  size: 18,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                _formatTime(message.createdAt),
                style: const TextStyle(
                  color: AppColors.mutedGrey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.softIvory,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warmBeige),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offerSkill.isEmpty
                            ? (isMine ? 'Your Role' : 'Their Role')
                            : (isMine ? 'You Offer' : 'They Offer'),
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        offerSkill.isNotEmpty ? offerSkill : 'Learner Only',
                        style: const TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.compare_arrows_rounded,
                    color: AppColors.royalPlum,
                    size: 18,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        requestSkill.isEmpty
                            ? (isMine ? 'Their Role' : 'Your Role')
                            : (isMine ? 'You Want' : 'They Want'),
                        style: const TextStyle(
                          color: AppColors.mutedGrey,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        requestSkill.isNotEmpty
                            ? requestSkill
                            : 'Learner Only',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (message.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"${message.text}"',
              style: const TextStyle(
                color: AppColors.mutedGrey,
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (swap != null && isIncoming) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSwapBusy ? null : onDeclineSwap,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: isSwapBusy ? null : onAcceptSwap,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Accept Swap'),
                  ),
                ),
              ],
            ),
          ] else if (swap != null && isOutgoingPending) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isSwapBusy ? null : onCancelSwap,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Cancel Request'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openFullImage(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.darkPlum,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.close_rounded,
                color: AppColors.pureWhite,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return 'Sending';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
