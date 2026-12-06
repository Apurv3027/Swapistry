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

class SkillCategoryInfo {
  const SkillCategoryInfo({
    required this.name,
    required this.tagline,
    required this.icon,
    required this.color,
    required this.sampleSkills,
  });

  final String name;
  final String tagline;
  final IconData icon;
  final Color color;
  final List<String> sampleSkills;
}

class CatalogSkillItem {
  const CatalogSkillItem({
    required this.name,
    required this.category,
    required this.defaultDescription,
    required this.icon,
  });

  final String name;
  final String category;
  final String defaultDescription;
  final IconData icon;
}

abstract final class SkillOptions {
  static const List<String> experiences = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  static const List<String> teachingExperiences = [
    'New to teaching',
    '6 months',
    '1 year',
    '2 years',
    '3+ years',
    '5+ years',
  ];

  static const List<String> teachingModes = [
    'Online',
    'Offline',
    'Both',
  ];

  static const List<String> availabilities = [
    'Today',
    'Tomorrow',
    'Weekdays',
    'Weekends',
    'Mornings',
    'Evenings',
    'Flexible',
  ];

  static const List<String> sessionDurations = [
    '30 mins',
    '45 mins',
    '1 hour',
    '1.5 hours',
    '2 hours',
  ];
}

abstract final class SkillCatalog {
  static const List<SkillCategoryInfo> categories = [
    SkillCategoryInfo(
      name: 'Photography',
      tagline: 'Portraits, editing, filmmaking',
      icon: Icons.camera_alt_outlined,
      color: AppColors.terracotta,
      sampleSkills: [
        'Portrait Photography',
        'Photo Editing',
        'Filmmaking',
        'Photography',
      ],
    ),
    SkillCategoryInfo(
      name: 'Music',
      tagline: 'Guitar, piano, vocals',
      icon: Icons.music_note_rounded,
      color: AppColors.mutedPlum,
      sampleSkills: [
        'Guitar',
        'Piano',
        'Vocals',
        'Music Production',
      ],
    ),
    SkillCategoryInfo(
      name: 'Programming',
      tagline: 'Flutter, web, backend',
      icon: Icons.code_rounded,
      color: AppColors.royalPlum,
      sampleSkills: [
        'Flutter Development',
        'Web Development',
        'Backend Development',
        'Python',
        'JavaScript',
        'Dart',
      ],
    ),
    SkillCategoryInfo(
      name: 'Design',
      tagline: 'UI/UX, graphics, branding',
      icon: Icons.design_services_rounded,
      color: AppColors.dustyLavender,
      sampleSkills: [
        'UI/UX Design',
        'Graphic Design',
        'Branding',
        'Figma',
      ],
    ),
    SkillCategoryInfo(
      name: 'Cooking',
      tagline: 'Baking, recipes, cuisine',
      icon: Icons.restaurant_menu_rounded,
      color: AppColors.champagneGold,
      sampleSkills: [
        'Baking',
        'Home Cooking & Recipes',
        'World Cuisine',
        'Cooking',
      ],
    ),
    SkillCategoryInfo(
      name: 'Fitness',
      tagline: 'Yoga, workouts, sports',
      icon: Icons.fitness_center_rounded,
      color: AppColors.sageGreen,
      sampleSkills: [
        'Yoga',
        'Strength Workouts',
        'Sports Coaching',
        'Fitness',
      ],
    ),
  ];

  static const List<String> allCategoryNames = [
    'Photography',
    'Music',
    'Programming',
    'Design',
    'Cooking',
    'Fitness',
    'Other',
  ];

  static const List<CatalogSkillItem> items = [
    // Photography
    CatalogSkillItem(
      name: 'Portrait Photography',
      category: 'Photography',
      defaultDescription: 'Lighting, framing, and posing for portraits',
      icon: Icons.portrait_outlined,
    ),
    CatalogSkillItem(
      name: 'Photo Editing',
      category: 'Photography',
      defaultDescription: 'Color grading, retouching, and Lightroom workflows',
      icon: Icons.tune_rounded,
    ),
    CatalogSkillItem(
      name: 'Filmmaking',
      category: 'Photography',
      defaultDescription: 'Storyboarding, shooting, and video editing',
      icon: Icons.videocam_outlined,
    ),
    CatalogSkillItem(
      name: 'Photography',
      category: 'Photography',
      defaultDescription: 'Camera fundamentals, composition, and exposure',
      icon: Icons.camera_alt_outlined,
    ),
    // Music
    CatalogSkillItem(
      name: 'Guitar',
      category: 'Music',
      defaultDescription: 'Acoustic and electric chords, strumming, and fingerstyle',
      icon: Icons.music_note_rounded,
    ),
    CatalogSkillItem(
      name: 'Piano',
      category: 'Music',
      defaultDescription: 'Scales, chords, sight-reading, and melodies',
      icon: Icons.piano_rounded,
    ),
    CatalogSkillItem(
      name: 'Vocals',
      category: 'Music',
      defaultDescription: 'Breath control, pitch training, and vocal performance',
      icon: Icons.mic_none_rounded,
    ),
    CatalogSkillItem(
      name: 'Music Production',
      category: 'Music',
      defaultDescription: 'Beat making, mixing, and DAW essentials',
      icon: Icons.graphic_eq_rounded,
    ),
    // Programming
    CatalogSkillItem(
      name: 'Flutter Development',
      category: 'Programming',
      defaultDescription: 'Flutter app development',
      icon: Icons.phone_iphone_rounded,
    ),
    CatalogSkillItem(
      name: 'Web Development',
      category: 'Programming',
      defaultDescription: 'Modern responsive websites and frontend frameworks',
      icon: Icons.web_rounded,
    ),
    CatalogSkillItem(
      name: 'Backend Development',
      category: 'Programming',
      defaultDescription: 'APIs, databases, and server-side architecture',
      icon: Icons.dns_outlined,
    ),
    CatalogSkillItem(
      name: 'Python',
      category: 'Programming',
      defaultDescription: 'Python scripting, automation, and data fundamentals',
      icon: Icons.terminal_rounded,
    ),
    CatalogSkillItem(
      name: 'JavaScript',
      category: 'Programming',
      defaultDescription: 'Core JavaScript, async programming, and DOM APIs',
      icon: Icons.bolt_rounded,
    ),
    CatalogSkillItem(
      name: 'Dart',
      category: 'Programming',
      defaultDescription: 'Dart language fundamentals and state management',
      icon: Icons.code_rounded,
    ),
    // Design
    CatalogSkillItem(
      name: 'UI/UX Design',
      category: 'Design',
      defaultDescription: 'Wireframing, prototyping, and user-centered interfaces',
      icon: Icons.design_services_rounded,
    ),
    CatalogSkillItem(
      name: 'Graphic Design',
      category: 'Design',
      defaultDescription: 'Visual layouts, typography, and digital graphics',
      icon: Icons.palette_outlined,
    ),
    CatalogSkillItem(
      name: 'Branding',
      category: 'Design',
      defaultDescription: 'Brand identity, logos, and visual systems',
      icon: Icons.auto_awesome_mosaic_outlined,
    ),
    CatalogSkillItem(
      name: 'Figma',
      category: 'Design',
      defaultDescription: 'Component libraries, auto-layout, and Figma prototyping',
      icon: Icons.layers_outlined,
    ),
    // Cooking
    CatalogSkillItem(
      name: 'Baking',
      category: 'Cooking',
      defaultDescription: 'Artisan breads, pastries, and dessert techniques',
      icon: Icons.cake_outlined,
    ),
    CatalogSkillItem(
      name: 'Home Cooking & Recipes',
      category: 'Cooking',
      defaultDescription: 'Everyday meal prep, knife skills, and balanced recipes',
      icon: Icons.soup_kitchen_outlined,
    ),
    CatalogSkillItem(
      name: 'World Cuisine',
      category: 'Cooking',
      defaultDescription: 'Regional spices, authentic dishes, and plating',
      icon: Icons.restaurant_menu_rounded,
    ),
    // Fitness
    CatalogSkillItem(
      name: 'Yoga',
      category: 'Fitness',
      defaultDescription: 'Mindful movement, flexibility, and breathing routines',
      icon: Icons.self_improvement_rounded,
    ),
    CatalogSkillItem(
      name: 'Strength Workouts',
      category: 'Fitness',
      defaultDescription: 'Bodyweight and resistance training fundamentals',
      icon: Icons.fitness_center_rounded,
    ),
    CatalogSkillItem(
      name: 'Sports Coaching',
      category: 'Fitness',
      defaultDescription: 'Drills, conditioning, and technique coaching',
      icon: Icons.sports_tennis_rounded,
    ),
  ];

  static const Map<String, SkillVisual> _visuals = {
    'flutter': SkillVisual(
      icon: Icons.phone_iphone_rounded,
      color: AppColors.royalPlum,
    ),
    'flutter development': SkillVisual(
      icon: Icons.phone_iphone_rounded,
      color: AppColors.royalPlum,
    ),
    'dart': SkillVisual(
      icon: Icons.code_rounded,
      color: AppColors.mutedPlum,
    ),
    'web development': SkillVisual(
      icon: Icons.web_rounded,
      color: AppColors.royalPlum,
    ),
    'backend development': SkillVisual(
      icon: Icons.dns_outlined,
      color: AppColors.mutedPlum,
    ),
    'ui/ux design': SkillVisual(
      icon: Icons.design_services_rounded,
      color: AppColors.terracotta,
    ),
    'branding': SkillVisual(
      icon: Icons.auto_awesome_mosaic_outlined,
      color: AppColors.dustyLavender,
    ),
    'figma': SkillVisual(
      icon: Icons.layers_outlined,
      color: AppColors.mutedPlum,
    ),
    'python': SkillVisual(
      icon: Icons.terminal_rounded,
      color: AppColors.sageGreen,
    ),
    'javascript': SkillVisual(
      icon: Icons.bolt_rounded,
      color: AppColors.champagneGold,
    ),
    'graphic design': SkillVisual(
      icon: Icons.palette_outlined,
      color: AppColors.dustyLavender,
    ),
    'photography': SkillVisual(
      icon: Icons.camera_alt_outlined,
      color: AppColors.terracotta,
    ),
    'portrait photography': SkillVisual(
      icon: Icons.portrait_outlined,
      color: AppColors.terracotta,
    ),
    'photo editing': SkillVisual(
      icon: Icons.tune_rounded,
      color: AppColors.terracotta,
    ),
    'filmmaking': SkillVisual(
      icon: Icons.videocam_outlined,
      color: AppColors.mutedPlum,
    ),
    'video editing': SkillVisual(
      icon: Icons.video_library_outlined,
      color: AppColors.mutedPlum,
    ),
    'guitar': SkillVisual(
      icon: Icons.music_note_rounded,
      color: AppColors.terracotta,
    ),
    'piano': SkillVisual(
      icon: Icons.piano_rounded,
      color: AppColors.mutedPlum,
    ),
    'vocals': SkillVisual(
      icon: Icons.mic_none_rounded,
      color: AppColors.royalPlum,
    ),
    'music production': SkillVisual(
      icon: Icons.graphic_eq_rounded,
      color: AppColors.mutedPlum,
    ),
    'baking': SkillVisual(
      icon: Icons.cake_outlined,
      color: AppColors.champagneGold,
    ),
    'home cooking & recipes': SkillVisual(
      icon: Icons.soup_kitchen_outlined,
      color: AppColors.terracotta,
    ),
    'world cuisine': SkillVisual(
      icon: Icons.restaurant_menu_rounded,
      color: AppColors.champagneGold,
    ),
    'cooking': SkillVisual(
      icon: Icons.restaurant_menu_rounded,
      color: AppColors.champagneGold,
    ),
    'yoga': SkillVisual(
      icon: Icons.self_improvement_rounded,
      color: AppColors.sageGreen,
    ),
    'strength workouts': SkillVisual(
      icon: Icons.fitness_center_rounded,
      color: AppColors.sageGreen,
    ),
    'sports coaching': SkillVisual(
      icon: Icons.sports_tennis_rounded,
      color: AppColors.sageGreen,
    ),
    'fitness': SkillVisual(
      icon: Icons.fitness_center_rounded,
      color: AppColors.sageGreen,
    ),
    'public speaking': SkillVisual(
      icon: Icons.record_voice_over_outlined,
      color: AppColors.royalPlum,
    ),
    'digital marketing': SkillVisual(
      icon: Icons.campaign_outlined,
      color: AppColors.champagneGold,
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

  static SkillCategoryInfo? categoryInfo(String categoryName) {
    final normalized = categoryName.trim().toLowerCase();
    for (final category in categories) {
      if (category.name.toLowerCase() == normalized) {
        return category;
      }
    }
    return null;
  }

  static String categoryForSkill(String skillName) {
    final normalized = skillName.trim().toLowerCase();
    for (final item in items) {
      if (item.name.toLowerCase() == normalized) {
        return item.category;
      }
    }
    if (normalized.contains('photo') || normalized.contains('film')) {
      return 'Photography';
    }
    if (normalized.contains('guitar') ||
        normalized.contains('piano') ||
        normalized.contains('vocal') ||
        normalized.contains('music')) {
      return 'Music';
    }
    if (normalized.contains('flutter') ||
        normalized.contains('dart') ||
        normalized.contains('python') ||
        normalized.contains('javascript') ||
        normalized.contains('code') ||
        normalized.contains('web') ||
        normalized.contains('backend')) {
      return 'Programming';
    }
    if (normalized.contains('design') ||
        normalized.contains('ui/ux') ||
        normalized.contains('brand') ||
        normalized.contains('figma')) {
      return 'Design';
    }
    if (normalized.contains('cook') ||
        normalized.contains('bak') ||
        normalized.contains('cuisine') ||
        normalized.contains('recipe')) {
      return 'Cooking';
    }
    if (normalized.contains('yoga') ||
        normalized.contains('fitness') ||
        normalized.contains('workout') ||
        normalized.contains('sport')) {
      return 'Fitness';
    }
    return 'Other';
  }

  static List<CatalogSkillItem> search(
    String query, {
    String? category,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final normalizedCategory = category?.trim().toLowerCase();

    return items.where((item) {
      if (normalizedCategory != null &&
          normalizedCategory.isNotEmpty &&
          normalizedCategory != 'all' &&
          item.category.toLowerCase() != normalizedCategory) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      return item.name.toLowerCase().contains(normalizedQuery) ||
          item.category.toLowerCase().contains(normalizedQuery) ||
          item.defaultDescription.toLowerCase().contains(normalizedQuery);
    }).toList();
  }
}
