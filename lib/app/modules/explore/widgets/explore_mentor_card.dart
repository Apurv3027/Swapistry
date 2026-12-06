import 'package:flutter/material.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/explore_models.dart';

class ExploreMentorCard extends StatelessWidget {
  const ExploreMentorCard({
    super.key,
    required this.candidate,
    required this.onTap,
  });

  final ExploreCandidate candidate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final user = candidate.user;
    final stats = user.statistics;
    final primarySkills = candidate.teachingSkills.isNotEmpty
        ? candidate.teachingSkills
        : candidate.learningSkills;
    final visibleSkills = primarySkills.take(3).toList();
    final remainingCount = primarySkills.length - visibleSkills.length;
    final firstSkill = primarySkills.isNotEmpty ? primarySkills.first : null;

    return Container(
      decoration: AppDecorations.card(radius: 22, withShadow: true),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: candidate.isReciprocalMatch
                              ? AppColors.sageGreen
                              : AppColors.champagneGold,
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.paleLavender,
                        backgroundImage: user.profileImageUrl.isNotEmpty
                            ? NetworkImage(user.profileImageUrl)
                            : null,
                        child: user.profileImageUrl.isEmpty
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
                            user.fullName.isNotEmpty
                                ? user.fullName
                                : 'Swapistry Mentor',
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
                                  candidate.distanceLabel.isNotEmpty
                                      ? candidate.distanceLabel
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
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.champagneGold.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: AppColors.darkPlum,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            stats.formattedRating,
                            style: const TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (stats.ratingCount > 0) ...[
                            const SizedBox(width: 2),
                            Text(
                              '(${stats.ratingCount})',
                              style: const TextStyle(
                                color: AppColors.mutedGrey,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (candidate.matchedWantToLearn.isNotEmpty ||
                    candidate.matchedCanTeachBack.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: candidate.isReciprocalMatch
                          ? AppColors.sageGreen.withValues(alpha: 0.14)
                          : AppColors.paleLavender.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          candidate.isReciprocalMatch
                              ? Icons.swap_horiz_rounded
                              : Icons.auto_awesome_rounded,
                          size: 16,
                          color: candidate.isReciprocalMatch
                              ? AppColors.sageGreen
                              : AppColors.royalPlum,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _matchSummaryText(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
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
                if (user.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    user.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.mutedGrey,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...visibleSkills.map((skill) {
                      final visual = SkillCatalog.visualFor(skill.name);
                      final isMatch = candidate.matchedWantToLearn.any(
                        (m) => m.toLowerCase() == skill.name.toLowerCase(),
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isMatch
                              ? AppColors.paleLavender
                              : AppColors.softIvory,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMatch
                                ? AppColors.royalPlum
                                : AppColors.warmBeige,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              visual.icon,
                              size: 14,
                              color: isMatch
                                  ? AppColors.royalPlum
                                  : visual.color,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${skill.name} · ${skill.experience}',
                              style: const TextStyle(
                                color: AppColors.darkPlum,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    if (remainingCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softIvory,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.warmBeige),
                        ),
                        child: Text(
                          '+$remainingCount more',
                          style: const TextStyle(
                            color: AppColors.mutedGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (firstSkill != null) ...[
                      Expanded(
                        child: Text(
                          '${firstSkill.teachingMode} · ${firstSkill.availability} · ${firstSkill.sessionDuration}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mutedGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else
                      const Spacer(),
                    ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'View Profile',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _matchSummaryText() {
    if (candidate.isReciprocalMatch) {
      return 'Great Swap: Teaches ${candidate.matchedWantToLearn.first} · Wants ${candidate.matchedCanTeachBack.first}';
    }
    if (candidate.matchedWantToLearn.isNotEmpty) {
      return 'Teaches ${candidate.matchedWantToLearn.join(', ')} (on your learning list)';
    }
    return 'Wants to learn ${candidate.matchedCanTeachBack.join(', ')}';
  }
}
