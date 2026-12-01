import 'package:cloud_firestore/cloud_firestore.dart';

import 'skill_model.dart';

abstract final class UserRoles {
  static const String teacher = 'teacher';
  static const String learner = 'learner';
  static const String both = 'both';

  static const List<String> defaultRoles = [teacher, learner];
  static const List<String> validRoles = [teacher, learner];
  static const List<String> validActiveModes = [both, teacher, learner];

  static String normalizeActiveRole(String? activeRole, List<String> roles) {
    if (roles.contains(teacher) && roles.contains(learner)) {
      return validActiveModes.contains(activeRole) ? activeRole! : both;
    }
    if (roles.contains(teacher)) return teacher;
    if (roles.contains(learner)) return learner;
    return both;
  }

  static String labelForRoles(List<String> roles) {
    final hasTeacher = roles.contains(teacher);
    final hasLearner = roles.contains(learner);
    if (hasTeacher && hasLearner) return 'Teacher + Learner';
    if (hasTeacher) return 'Teacher';
    if (hasLearner) return 'Learner';
    return 'Teacher + Learner';
  }
}

class ProfileStatistics {
  const ProfileStatistics({
    this.totalSessionsCompleted = 0,
    this.totalHoursTaught = 0.0,
    this.totalHoursLearned = 0.0,
    this.creditsEarned = 0,
    this.creditsSpent = 0,
    this.averageRating = 0.0,
    this.ratingCount = 0,
  });

  final int totalSessionsCompleted;
  final double totalHoursTaught;
  final double totalHoursLearned;
  final int creditsEarned;
  final int creditsSpent;
  final double averageRating;
  final int ratingCount;

  String get formattedHoursTaught => formatHours(totalHoursTaught);
  String get formattedHoursLearned => formatHours(totalHoursLearned);
  String get formattedRating => averageRating.toStringAsFixed(1);

  static String formatHours(double hours) {
    final safe = hours < 0 ? 0.0 : hours;
    if (safe == safe.roundToDouble()) {
      return '${safe.toInt()}h';
    }
    return '${safe.toStringAsFixed(1)}h';
  }

  ProfileStatistics copyWith({
    int? totalSessionsCompleted,
    double? totalHoursTaught,
    double? totalHoursLearned,
    int? creditsEarned,
    int? creditsSpent,
    double? averageRating,
    int? ratingCount,
  }) {
    return ProfileStatistics(
      totalSessionsCompleted:
          totalSessionsCompleted ?? this.totalSessionsCompleted,
      totalHoursTaught: totalHoursTaught ?? this.totalHoursTaught,
      totalHoursLearned: totalHoursLearned ?? this.totalHoursLearned,
      creditsEarned: creditsEarned ?? this.creditsEarned,
      creditsSpent: creditsSpent ?? this.creditsSpent,
      averageRating: averageRating ?? this.averageRating,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalSessionsCompleted': totalSessionsCompleted,
      'totalHoursTaught': totalHoursTaught,
      'totalHoursLearned': totalHoursLearned,
      'creditsEarned': creditsEarned,
      'creditsSpent': creditsSpent,
      'averageRating': averageRating,
      'ratingCount': ratingCount,
    };
  }

  factory ProfileStatistics.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ProfileStatistics();

    return ProfileStatistics(
      totalSessionsCompleted: _asInt(map['totalSessionsCompleted']),
      totalHoursTaught: _asDouble(map['totalHoursTaught']),
      totalHoursLearned: _asDouble(map['totalHoursLearned']),
      creditsEarned: _asInt(map['creditsEarned']),
      creditsSpent: _asInt(map['creditsSpent']),
      averageRating: _asDouble(map['averageRating']).clamp(0.0, 5.0),
      ratingCount: _asInt(map['ratingCount']),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) return value < 0 ? 0 : value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value) ?? 0;
      return parsed < 0 ? 0 : parsed;
    }
    return 0;
  }

  static double _asDouble(dynamic value) {
    if (value is double) return value < 0 ? 0.0 : value;
    if (value is num) return value < 0 ? 0.0 : value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value) ?? 0.0;
      return parsed < 0 ? 0.0 : parsed;
    }
    return 0.0;
  }
}

class UserModel {
  final String uid;
  final String fullName;
  final String email;

  final String profileImageUrl;
  final String profileImagePublicId;

  final String bio;
  final Map<String, dynamic> location;

  final String authProvider;
  final bool emailVerified;

  final List<String> roles;
  final String activeRole;

  final List<Map<String, dynamic>> teachingSkills;
  final List<Map<String, dynamic>> learningSkills;

  final int credits;
  final ProfileStatistics statistics;
  final String accountStatus;

  final bool isOnboardingCompleted;
  final int profileCompletionPercentage;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.profileImageUrl = '',
    this.profileImagePublicId = '',
    this.bio = '',
    this.location = const {},
    required this.authProvider,
    this.emailVerified = false,
    this.roles = UserRoles.defaultRoles,
    this.activeRole = UserRoles.both,
    this.teachingSkills = const [],
    this.learningSkills = const [],
    this.credits = 100,
    this.statistics = const ProfileStatistics(),
    this.accountStatus = 'active',
    this.isOnboardingCompleted = false,
    this.profileCompletionPercentage = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get isTeacher => roles.contains(UserRoles.teacher);
  bool get isLearner => roles.contains(UserRoles.learner);
  bool get isDualRole => isTeacher && isLearner;
  String get roleLabel => UserRoles.labelForRoles(roles);

  List<SkillModel> get teachingSkillModels =>
      teachingSkills.map(SkillModel.fromMap).toList();

  List<SkillModel> get learningSkillModels =>
      learningSkills.map(SkillModel.fromMap).toList();

  String get city => (location['city'] as String? ?? '').trim();
  String get country => (location['country'] as String? ?? '').trim();
  String get countryCode => (location['countryCode'] as String? ?? '').trim();
  String get locationDisplay =>
      [city, country].where((part) => part.isNotEmpty).join(', ');

  static Map<String, dynamic> buildLocationMap({
    required String city,
    required String country,
    String countryCode = '',
    double? latitude,
    double? longitude,
  }) {
    final trimmedCity = city.trim();
    final trimmedCountry = country.trim();
    final trimmedCode = countryCode.trim().toUpperCase();

    return <String, dynamic>{
      'city': trimmedCity,
      'country': trimmedCountry,
      if (trimmedCity.isNotEmpty) 'cityNormalized': trimmedCity.toLowerCase(),
      if (trimmedCountry.isNotEmpty)
        'countryNormalized': trimmedCountry.toLowerCase(),
      if (trimmedCode.isNotEmpty) 'countryCode': trimmedCode,
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
      },
    };
  }

  UserModel copyWith({
    String? fullName,
    String? profileImageUrl,
    String? profileImagePublicId,
    String? bio,
    Map<String, dynamic>? location,
    bool? emailVerified,
    List<String>? roles,
    String? activeRole,
    List<Map<String, dynamic>>? teachingSkills,
    List<Map<String, dynamic>>? learningSkills,
    int? credits,
    ProfileStatistics? statistics,
    String? accountStatus,
    bool? isOnboardingCompleted,
    int? profileCompletionPercentage,
  }) {
    final nextRoles = roles ?? this.roles;
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      profileImagePublicId: profileImagePublicId ?? this.profileImagePublicId,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      authProvider: authProvider,
      emailVerified: emailVerified ?? this.emailVerified,
      roles: nextRoles,
      activeRole: UserRoles.normalizeActiveRole(
        activeRole ?? this.activeRole,
        nextRoles,
      ),
      teachingSkills: teachingSkills ?? this.teachingSkills,
      learningSkills: learningSkills ?? this.learningSkills,
      credits: credits ?? this.credits,
      statistics: statistics ?? this.statistics,
      accountStatus: accountStatus ?? this.accountStatus,
      isOnboardingCompleted:
          isOnboardingCompleted ?? this.isOnboardingCompleted,
      profileCompletionPercentage:
          profileCompletionPercentage ?? this.profileCompletionPercentage,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'profileImageUrl': profileImageUrl,
      'profileImagePublicId': profileImagePublicId,
      'bio': bio,
      'location': location,
      'authProvider': authProvider,
      'emailVerified': emailVerified,
      'roles': roles,
      'activeRole': UserRoles.normalizeActiveRole(activeRole, roles),
      'teachingSkills': teachingSkills,
      'learningSkills': learningSkills,
      'credits': credits,
      'statistics': statistics.toMap(),
      'accountStatus': accountStatus,
      'isOnboardingCompleted': isOnboardingCompleted,
      'profileCompletionPercentage': profileCompletionPercentage,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final rawRoles = (map['roles'] as List<dynamic>?)
        ?.map((role) => role.toString())
        .where((role) => UserRoles.validRoles.contains(role))
        .toSet()
        .toList();
    final parsedRoles = (rawRoles == null || rawRoles.isEmpty)
        ? UserRoles.defaultRoles
        : rawRoles;
    final parsedActiveRole = UserRoles.normalizeActiveRole(
      map['activeRole'] as String?,
      parsedRoles,
    );

    final rawStats = map['statistics'];
    final statsMap = rawStats is Map
        ? Map<String, dynamic>.from(rawStats)
        : <String, dynamic>{
            if (map.containsKey('totalSessionsCompleted'))
              'totalSessionsCompleted': map['totalSessionsCompleted'],
            if (map.containsKey('totalHoursTaught'))
              'totalHoursTaught': map['totalHoursTaught'],
            if (map.containsKey('totalHoursLearned'))
              'totalHoursLearned': map['totalHoursLearned'],
            if (map.containsKey('creditsEarned'))
              'creditsEarned': map['creditsEarned'],
            if (map.containsKey('creditsSpent'))
              'creditsSpent': map['creditsSpent'],
            if (map.containsKey('averageRating'))
              'averageRating': map['averageRating'],
            if (map.containsKey('ratingCount'))
              'ratingCount': map['ratingCount'],
          };

    return UserModel(
      uid: map['uid'] ?? '',
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      profileImageUrl: map['profileImageUrl'] ?? '',
      profileImagePublicId: map['profileImagePublicId'] ?? '',
      bio: map['bio'] ?? '',
      location: Map<String, dynamic>.from(map['location'] ?? {}),
      authProvider: map['authProvider'] ?? 'email',
      emailVerified: map['emailVerified'] ?? false,
      roles: parsedRoles,
      activeRole: parsedActiveRole,
      teachingSkills: List<Map<String, dynamic>>.from(
        (map['teachingSkills'] ?? []).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      ),
      learningSkills: List<Map<String, dynamic>>.from(
        (map['learningSkills'] ?? []).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      ),
      credits: map['credits'] ?? 100,
      statistics: ProfileStatistics.fromMap(statsMap),
      accountStatus: map['accountStatus'] ?? 'active',
      isOnboardingCompleted: map['isOnboardingCompleted'] ?? false,
      profileCompletionPercentage: map['profileCompletionPercentage'] ?? 0,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
