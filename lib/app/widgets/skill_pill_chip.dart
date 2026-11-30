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
    final backgroundColor = selected ? AppColors.midnight : Colors.white;
    final textColor = selected ? Colors.white : AppColors.midnight;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(28),
      elevation: selected ? 4 : 2,
      shadowColor: Colors.black.withValues(alpha: 0.14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: selected
                ? Border.all(
                    color: AppColors.alabaster.withValues(alpha: 0.7),
                    width: 1.4,
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                visual.icon,
                size: 18,
                color: selected ? AppColors.alabaster : visual.color,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  subtitle != null && subtitle!.isNotEmpty
                      ? '$label · $subtitle'
                      : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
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
                        ? AppColors.alabaster
                        : AppColors.slateBlue,
                  ),
                ),
              ] else if (selected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.alabaster,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
