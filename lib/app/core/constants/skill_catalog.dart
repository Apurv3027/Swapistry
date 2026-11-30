import 'package:flutter/material.dart';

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
      color: Color(0xFF0284C7),
    ),
    'dart': SkillVisual(
      icon: Icons.code_rounded,
      color: Color(0xFF2563EB),
    ),
    'ui/ux design': SkillVisual(
      icon: Icons.design_services_rounded,
      color: Color(0xFFEC4899),
    ),
    'python': SkillVisual(
      icon: Icons.terminal_rounded,
      color: Color(0xFF059669),
    ),
    'javascript': SkillVisual(
      icon: Icons.bolt_rounded,
      color: Color(0xFFD97706),
    ),
    'graphic design': SkillVisual(
      icon: Icons.palette_outlined,
      color: Color(0xFF7C3AED),
    ),
    'photography': SkillVisual(
      icon: Icons.camera_alt_outlined,
      color: Color(0xFFDC2626),
    ),
    'video editing': SkillVisual(
      icon: Icons.video_library_outlined,
      color: Color(0xFF0D9488),
    ),
    'guitar': SkillVisual(
      icon: Icons.music_note_rounded,
      color: Color(0xFFEA580C),
    ),
    'public speaking': SkillVisual(
      icon: Icons.record_voice_over_outlined,
      color: Color(0xFF4F46E5),
    ),
    'digital marketing': SkillVisual(
      icon: Icons.campaign_outlined,
      color: Color(0xFF0891B2),
    ),
    'data analysis': SkillVisual(
      icon: Icons.analytics_outlined,
      color: Color(0xFF16A34A),
    ),
  };

  static SkillVisual visualFor(String skillName) {
    return _visuals[skillName.trim().toLowerCase()] ??
        const SkillVisual(
          icon: Icons.auto_awesome_rounded,
          color: Color(0xFF415A77),
        );
  }
}
