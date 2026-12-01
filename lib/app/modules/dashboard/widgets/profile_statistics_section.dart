import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/user_model.dart';

class _StatItemData {
  const _StatItemData({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.badgeColor,
    this.trailingIcon,
    this.trailingText,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color badgeColor;
  final IconData? trailingIcon;
  final String? trailingText;
}

class ProfileStatisticsSection extends StatelessWidget {
  const ProfileStatisticsSection({
    super.key,
    required this.statistics,
    this.isCompact = false,
  });

  final ProfileStatistics statistics;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final items = <_StatItemData>[
      _StatItemData(
        label: 'Sessions Completed',
        value: '${statistics.totalSessionsCompleted}',
        icon: Icons.event_available_rounded,
        iconColor: AppColors.royalPlum,
        badgeColor: AppColors.paleLavender,
      ),
      _StatItemData(
        label: 'Hours Taught',
        value: statistics.formattedHoursTaught,
        icon: Icons.school_outlined,
        iconColor: AppColors.terracotta,
        badgeColor: AppColors.terracotta.withValues(alpha: 0.16),
      ),
      _StatItemData(
        label: 'Hours Learned',
        value: statistics.formattedHoursLearned,
        icon: Icons.menu_book_rounded,
        iconColor: AppColors.mutedPlum,
        badgeColor: AppColors.paleLavender,
      ),
      _StatItemData(
        label: 'Credits Earned',
        value: '${statistics.creditsEarned}',
        icon: Icons.trending_up_rounded,
        iconColor: AppColors.sageGreen,
        badgeColor: AppColors.sageGreen.withValues(alpha: 0.18),
      ),
      _StatItemData(
        label: 'Credits Spent',
        value: '${statistics.creditsSpent}',
        icon: Icons.toll_rounded,
        iconColor: AppColors.terracotta,
        badgeColor: AppColors.terracotta.withValues(alpha: 0.16),
      ),
      _StatItemData(
        label: 'Average Rating',
        value: statistics.formattedRating,
        icon: Icons.star_rounded,
        iconColor: AppColors.darkPlum,
        badgeColor: AppColors.champagneGold.withValues(alpha: 0.35),
        trailingIcon: Icons.star_rounded,
        trailingText: statistics.ratingCount > 0
            ? '(${statistics.ratingCount})'
            : null,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Profile Statistics',
          style: TextStyle(
            color: AppColors.darkPlum,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = isCompact ? 10.0 : 12.0;
            final columns = constraints.maxWidth >= 460 ? 3 : 2;
            final tileWidth =
                (constraints.maxWidth - (spacing * (columns - 1))) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: items
                  .map(
                    (item) => SizedBox(
                      width: tileWidth,
                      child: _StatCard(item: item, isCompact: isCompact),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.item,
    required this.isCompact,
  });

  final _StatItemData item;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 12 : 14),
      decoration: AppDecorations.card(radius: 18, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.badgeColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.icon,
              size: 18,
              color: item.iconColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  item.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: isCompact ? 19 : 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              if (item.trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(
                  item.trailingIcon,
                  size: 18,
                  color: AppColors.champagneGold,
                ),
              ],
              if (item.trailingText != null) ...[
                const SizedBox(width: 4),
                Text(
                  item.trailingText!,
                  style: const TextStyle(
                    color: AppColors.mutedGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.mutedGrey,
              fontSize: isCompact ? 12 : 12.5,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
