import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class UserRoles {
  static const String teacher = 'teacher';
  static const String learner = 'learner';
  static const String both = 'both';

  static const List<String> defaultRoles = [teacher, learner];
  static const List<String> validRoles = [teacher, learner];
  static const List<String> validActiveModes = [both, teacher, learner];

  static String normalizeActiveRole(
    String? activeRole,
    List<String> roles,
  ) {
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
