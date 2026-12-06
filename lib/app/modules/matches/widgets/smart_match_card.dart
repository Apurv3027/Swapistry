import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';
import '../models/smart_match_model.dart';

class SmartMatchCard extends StatefulWidget {
  const SmartMatchCard({
    super.key,
    required this.match,
    required this.myUid,
    this.existingSwap,
    required this.onRequestSwap,
    this.onRespondToSwap,
    this.onViewProfile,
    this.onChat,
  });

  final SmartMatchResult match;
  final String myUid;
  final SwapModel? existingSwap;
  final VoidCallback onRequestSwap;
  final VoidCallback? onRespondToSwap;
  final VoidCallback? onViewProfile;
  final VoidCallback? onChat;

  @override
  State<SmartMatchCard> createState() => _SmartMatchCardState();
}

class _SmartMatchCardState extends State<SmartMatchCard> {
  bool _showBreakdown = false;

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    final partner = match.partner;
    final breakdown = match.breakdown;
    final stats = partner.statistics;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 22, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: match.isPerfectMatch
                        ? AppColors.sageGreen
                        : AppColors.champagneGold,
                    width: 2.2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.paleLavender,
                  backgroundImage: partner.profileImageUrl.isNotEmpty
                      ? NetworkImage(partner.profileImageUrl)
                      : null,
                  child: partner.profileImageUrl.isEmpty
                      ? const Icon(
                          Icons.person_outline,
                          color: AppColors.royalPlum,
                          size: 24,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.fullName.isNotEmpty
                          ? partner.fullName
                          : 'Swapistry Peer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.mutedGrey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            match.locationLabel.isNotEmpty
                                ? match.locationLabel
                                : 'Location flexible',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.mutedGrey,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _StatusBadge(
                          label: match.matchTierLabel,
                          backgroundColor: match.isPerfectMatch
                              ? AppColors.sageGreen.withValues(alpha: 0.16)
                              : AppColors.paleLavender,
                          textColor: match.isPerfectMatch
                              ? AppColors.darkPlum
                              : AppColors.royalPlum,
                          icon: match.isPerfectMatch
                              ? Icons.swap_horiz_rounded
                              : Icons.auto_awesome_rounded,
                        ),
                        if (stats.averageRating > 0)
                          _StatusBadge(
                            label:
                                '${stats.formattedRating} (${stats.totalSessionsCompleted})',
                            backgroundColor:
                                AppColors.champagneGold.withValues(alpha: 0.25),
                            textColor: AppColors.darkPlum,
                            icon: Icons.star_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.royalPlum,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.champagneGold.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${match.roundedScore}%',
                      style: const TextStyle(
                        color: AppColors.pureWhite,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'Match',
                      style: TextStyle(
                        color: AppColors.champagneGold,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.softIvory,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warmBeige),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (match.theyTeachYouWant.isNotEmpty)
                  _ExchangeRow(
                    icon: Icons.school_outlined,
                    iconColor: AppColors.terracotta,
                    label: 'They teach you:',
                    skills: match.theyTeachYouWant.map((s) => s.name).join(', '),
                  ),
                if (match.theyTeachYouWant.isNotEmpty &&
                    match.youTeachTheyWant.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1, color: AppColors.warmBeige),
                  ),
                if (match.youTeachTheyWant.isNotEmpty)
                  _ExchangeRow(
                    icon: Icons.volunteer_activism_outlined,
                    iconColor: AppColors.royalPlum,
                    label: 'They want to learn:',
                    skills: match.youTeachTheyWant.map((s) => s.name).join(', '),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => setState(() => _showBreakdown = !_showBreakdown),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 16,
                    color: AppColors.mutedPlum,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Match Score Breakdown (S · L · E · A · R)',
                      style: TextStyle(
                        color: AppColors.mutedPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _showBreakdown
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.mutedPlum,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_showBreakdown) ...[
            const SizedBox(height: 8),
            _FactorBar(
              label: 'Skills (40%)',
              score: breakdown.skillScore,
              color: AppColors.royalPlum,
            ),
            const SizedBox(height: 6),
            _FactorBar(
              label: 'Location (20%)',
              score: breakdown.locationScore,
              color: AppColors.terracotta,
            ),
            const SizedBox(height: 6),
            _FactorBar(
              label: 'Experience (15%)',
              score: breakdown.experienceScore,
              color: AppColors.mutedPlum,
            ),
            const SizedBox(height: 6),
            _FactorBar(
              label: 'Availability (15%)',
              score: breakdown.availabilityScore,
              color: AppColors.sageGreen,
            ),
            const SizedBox(height: 6),
            _FactorBar(
              label: 'Rating (10%)',
              score: breakdown.ratingScore,
              color: AppColors.champagneGold,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (widget.onViewProfile != null) ...[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: widget.onViewProfile,
                      child: const Text(
                        'View Profile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (widget.onChat != null) ...[
                SizedBox(
                  width: 44,
                  height: 44,
                  child: OutlinedButton(
                    onPressed: widget.onChat,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 44,
                  child: _buildActionButton(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    final swap = widget.existingSwap;
    if (swap != null) {
      if (swap.isConfirmedActive) {
        return ElevatedButton.icon(
          onPressed: widget.onRespondToSwap,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.sageGreen,
            foregroundColor: AppColors.pureWhite,
          ),
          icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
          label: const Text(
            'Swap Active',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }
      if (swap.isIncomingFor(widget.myUid)) {
        return ElevatedButton.icon(
          onPressed: widget.onRespondToSwap,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.champagneGold,
            foregroundColor: AppColors.darkPlum,
          ),
          icon: const Icon(Icons.mark_email_unread_outlined, size: 17),
          label: const Text(
            'Respond to Request',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }
      return OutlinedButton.icon(
        onPressed: widget.onRespondToSwap,
        icon: const Icon(Icons.hourglass_top_rounded, size: 16),
        label: const Text(
          'Pending Acceptance',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: widget.onRequestSwap,
      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
      label: const Text(
        'Request Swap',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    required this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeRow extends StatelessWidget {
  const _ExchangeRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.skills,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String skills;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: AppColors.darkPlum,
                fontSize: 12.5,
                height: 1.35,
              ),
              children: [
                TextSpan(
                  text: '$label ',
                  style: const TextStyle(
                    color: AppColors.mutedGrey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: skills,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FactorBar extends StatelessWidget {
  const _FactorBar({
    required this.label,
    required this.score,
    required this.color,
  });

  final String label;
  final double score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0.0, 100.0);
    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: clamped / 100.0,
              minHeight: 7,
              backgroundColor: AppColors.warmBeige,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 30,
          child: Text(
            '${clamped.round()}',
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
