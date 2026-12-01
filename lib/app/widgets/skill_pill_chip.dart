import 'package:flutter/material.dart';

import '../core/constants/skill_catalog.dart';
import '../core/theme/app_colors.dart';

class SkillPillChip extends StatelessWidget {
  const SkillPillChip({
    super.key,
    required this.label,
    this.subtitle,
    this.selected = false,
    this.onTap,
    this.onDelete,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final visual = SkillCatalog.visualFor(label);
    final backgroundColor =
        selected ? AppColors.paleLavender : AppColors.pureWhite;
    const textColor = AppColors.darkPlum;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(28),
      elevation: selected ? 2 : 1,
      shadowColor: AppColors.darkPlum.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: selected ? AppColors.royalPlum : AppColors.warmBeige,
              width: selected ? 1.4 : 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                visual.icon,
                size: 18,
                color: selected ? AppColors.royalPlum : visual.color,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  subtitle != null && subtitle!.isNotEmpty
                      ? '$label · $subtitle'
                      : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onDelete,
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: selected
                        ? AppColors.royalPlum
                        : AppColors.mutedGrey,
                  ),
                ),
              ] else if (selected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.royalPlum,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
