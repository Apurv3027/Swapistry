import '../../core/constants/skill_catalog.dart';

class SkillModel {
  const SkillModel({
    required this.id,
    required this.name,
    required this.category,
    required this.experience,
    this.teachingExperience = '1 year',
    this.description = '',
    this.teachingMode = 'Both',
    this.availability = 'Weekends',
    this.sessionDuration = '1 hour',
    this.isSuggested = false,
  });

  final String id;
  final String name;
  final String category;
  final String experience;
  final String teachingExperience;
  final String description;
  final String teachingMode;
  final String availability;
  final String sessionDuration;
  final bool isSuggested;

  SkillModel copyWith({
    String? id,
    String? name,
    String? category,
    String? experience,
    String? teachingExperience,
    String? description,
    String? teachingMode,
    String? availability,
    String? sessionDuration,
    bool? isSuggested,
  }) {
    return SkillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      experience: experience ?? this.experience,
      teachingExperience: teachingExperience ?? this.teachingExperience,
      description: description ?? this.description,
      teachingMode: teachingMode ?? this.teachingMode,
      availability: availability ?? this.availability,
      sessionDuration: sessionDuration ?? this.sessionDuration,
      isSuggested: isSuggested ?? this.isSuggested,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name.trim(),
      'category': category.trim(),
      'experience': experience.trim(),
      // Preserves compatibility with legacy readers expecting `level`.
      'level': experience.trim(),
      'teachingExperience': teachingExperience.trim(),
      'description': description.trim(),
      'teachingMode': teachingMode.trim(),
      'availability': availability.trim(),
      'sessionDuration': sessionDuration.trim(),
      'isSuggested': isSuggested,
    };
  }

  factory SkillModel.fromMap(Map<String, dynamic> map) {
    final name = (map['name'] as String? ?? '').trim();
    final rawCategory = (map['category'] as String? ?? '').trim();
    final resolvedCategory = rawCategory.isNotEmpty
        ? rawCategory
        : SkillCatalog.categoryForSkill(name);

    final rawExperience =
        (map['experience'] as String? ?? map['level'] as String? ?? '').trim();
    final resolvedExperience =
        rawExperience.isNotEmpty ? rawExperience : 'Intermediate';

    final rawTeachingExperience =
        (map['teachingExperience'] as String? ?? '').trim();
    final rawMode = (map['teachingMode'] as String? ?? '').trim();
    final rawAvailability = (map['availability'] as String? ?? '').trim();
    final rawDuration = (map['sessionDuration'] as String? ?? '').trim();
    final rawId = (map['id'] as String? ?? '').trim();

    return SkillModel(
      id: rawId.isNotEmpty ? rawId : _legacyId(name),
      name: name,
      category: resolvedCategory,
      experience: resolvedExperience,
      teachingExperience: rawTeachingExperience.isNotEmpty
          ? rawTeachingExperience
          : '1 year',
      description: (map['description'] as String? ?? '').trim(),
      teachingMode: SkillOptions.teachingModes.contains(rawMode)
          ? rawMode
          : 'Both',
      availability: rawAvailability.isNotEmpty ? rawAvailability : 'Weekends',
      sessionDuration: rawDuration.isNotEmpty ? rawDuration : '1 hour',
      isSuggested: map['isSuggested'] == true,
    );
  }

  static String _legacyId(String skillName) {
    final slug = skillName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'legacy_${slug.isEmpty ? 'skill' : slug}';
  }

  static String generateId(String skillName) {
    final slug = skillName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = DateTime.now().microsecondsSinceEpoch;
    return '${slug.isEmpty ? 'skill' : slug}_$suffix';
  }
}

class SkillSuggestionModel {
  const SkillSuggestionModel({
    required this.name,
    required this.category,
    required this.suggestedByUid,
    this.description = '',
  });

  final String name;
  final String category;
  final String suggestedByUid;
  final String description;

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'nameNormalized': name.trim().toLowerCase(),
      'category': category.trim(),
      'description': description.trim(),
      'suggestedByUid': suggestedByUid,
      'status': 'pending',
    };
  }
}
