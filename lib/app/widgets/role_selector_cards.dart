import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../data/models/user_model.dart';

class RoleMetadata {
  const RoleMetadata({
    required this.keyName,
    required this.title,
    required this.tagline,
    required this.highlights,
    required this.icon,
  });

  final String keyName;
  final String title;
  final String tagline;
  final List<String> highlights;
  final IconData icon;

  static const RoleMetadata teacher = RoleMetadata(
    keyName: UserRoles.teacher,
    title: 'Teacher',
    tagline: 'Share knowledge & earn credits',
    highlights: [
      'Share your knowledge',
      'Offer learning sessions',
      'Help other users',
      'Earn skill credits',
    ],
    icon: Icons.school_outlined,
  );

  static const RoleMetadata learner = RoleMetadata(
    keyName: UserRoles.learner,
    title: 'Learner',
    tagline: 'Discover skills & spend credits',
    highlights: [
      'Discover new skills',
      'Find suitable mentors',
      'Book learning sessions',
      'Spend skill credits',
    ],
    icon: Icons.explore_outlined,
  );

  static const List<RoleMetadata> all = [teacher, learner];
}

class RoleSelectionTile extends StatelessWidget {
  const RoleSelectionTile({
    super.key,
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final RoleMetadata role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.oxfordBlue : AppColors.scaffoldBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.oxfordBlue : AppColors.alabaster,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.16)
                      : AppColors.alabaster,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  role.icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.oxfordBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.title,
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.midnight,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.tagline,
                      style: TextStyle(
                        color: selected
                            ? AppColors.alabaster
                            : AppColors.steelBlue,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? Colors.white : AppColors.slateBlue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
