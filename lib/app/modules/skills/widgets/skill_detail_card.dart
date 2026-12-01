import 'package:flutter/material.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/skill_model.dart';

class SkillDetailCard extends StatelessWidget {
  const SkillDetailCard({
    super.key,
    required this.skill,
    required this.isTeaching,
    this.onEdit,
    this.onDelete,
  });

  final SkillModel skill;
  final bool isTeaching;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final visual = SkillCatalog.visualFor(skill.name);
    final categoryInfo = SkillCatalog.categoryInfo(skill.category);
    final accentColor = categoryInfo?.color ?? visual.color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 20, withShadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  visual.icon,
                  size: 20,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skill.name,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _TagPill(
                          label: skill.category,
                          backgroundColor: AppColors.paleLavender,
                          textColor: AppColors.royalPlum,
                        ),
                        if (skill.isSuggested)
                          _TagPill(
                            label: 'Suggested',
                            backgroundColor:
                                AppColors.champagneGold.withValues(alpha: 0.28),
                            textColor: AppColors.darkPlum,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  tooltip: 'Edit skill',
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.mutedPlum,
                  ),
                ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete skill',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          if (skill.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              skill.description,
              style: const TextStyle(
                color: AppColors.mutedGrey,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetadataChip(
                icon: Icons.workspace_premium_outlined,
                label: 'Experience: ${skill.experience}',
              ),
              if (isTeaching)
                _MetadataChip(
                  icon: Icons.history_edu_outlined,
                  label: 'Teaching: ${skill.teachingExperience}',
                ),
              _MetadataChip(
                icon: skill.teachingMode == 'Online'
                    ? Icons.videocam_outlined
                    : skill.teachingMode == 'Offline'
                        ? Icons.location_on_outlined
                        : Icons.swap_horiz_rounded,
                label: 'Mode: ${skill.teachingMode}',
              ),
              _MetadataChip(
                icon: Icons.calendar_today_outlined,
                label: 'Availability: ${skill.availability}',
              ),
              _MetadataChip(
                icon: Icons.schedule_rounded,
                label: 'Duration: ${skill.sessionDuration}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softIvory,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warmBeige),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.royalPlum),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.darkPlum,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
