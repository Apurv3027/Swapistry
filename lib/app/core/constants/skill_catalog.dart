import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SkillVisual {
  const SkillVisual({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;
}

abstract final class SkillCatalog {
  static const Map<String, SkillVisual> _visuals = {
    'flutter': SkillVisual(
      icon: Icons.phone_iphone_rounded,
      color: AppColors.royalPlum,
    ),
    'dart': SkillVisual(
      icon: Icons.code_rounded,
      color: AppColors.mutedPlum,
    ),
    'ui/ux design': SkillVisual(
      icon: Icons.design_services_rounded,
      color: AppColors.terracotta,
    ),
    'python': SkillVisual(
      icon: Icons.terminal_rounded,
      color: AppColors.sageGreen,
    ),
    'javascript': SkillVisual(
      icon: Icons.bolt_rounded,
      color: Color(0xFFB59148),
    ),
    'graphic design': SkillVisual(
      icon: Icons.palette_outlined,
      color: AppColors.dustyLavender,
    ),
    'photography': SkillVisual(
      icon: Icons.camera_alt_outlined,
      color: AppColors.terracotta,
    ),
    'video editing': SkillVisual(
      icon: Icons.video_library_outlined,
      color: AppColors.mutedPlum,
    ),
    'guitar': SkillVisual(
      icon: Icons.music_note_rounded,
      color: Color(0xFF9E6248),
    ),
    'public speaking': SkillVisual(
      icon: Icons.record_voice_over_outlined,
      color: AppColors.royalPlum,
    ),
    'digital marketing': SkillVisual(
      icon: Icons.campaign_outlined,
      color: Color(0xFFB59148),
    ),
    'data analysis': SkillVisual(
      icon: Icons.analytics_outlined,
      color: AppColors.sageGreen,
    ),
  };

  static SkillVisual visualFor(String skillName) {
    return _visuals[skillName.trim().toLowerCase()] ??
        const SkillVisual(
          icon: Icons.auto_awesome_rounded,
          color: AppColors.mutedPlum,
        );
  }
}
