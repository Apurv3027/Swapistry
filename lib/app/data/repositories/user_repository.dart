import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<bool> createUserIfNotExists(UserModel user) async {
    final userRef = _users.doc(user.uid);

    return _firestore.runTransaction<bool>((transaction) async {
      final snapshot = await transaction.get(userRef);

      if (snapshot.exists) {
        return false;
      }

      transaction.set(userRef, user.toMap());

      return true;
    });
  }

  Future<UserModel?> getUser(String uid) async {
    final snapshot = await _users.doc(uid).get();

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return UserModel.fromMap(snapshot.data()!);
  }

  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      return UserModel.fromMap(snapshot.data()!);
    });
  }

  Stream<List<UserModel>> watchDiscoverableUsers({int limit = 100}) {
    return _users.limit(limit).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            if ((data['uid'] as String? ?? '').isEmpty) {
              data['uid'] = doc.id;
            }
            return UserModel.fromMap(data);
          })
          .where((user) => user.uid.isNotEmpty)
          .toList();
    });
  }

  Future<List<UserModel>> fetchDiscoverableUsers({int limit = 100}) async {
    final snapshot = await _users.limit(limit).get();
    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          if ((data['uid'] as String? ?? '').isEmpty) {
            data['uid'] = doc.id;
          }
          return UserModel.fromMap(data);
        })
        .where((user) => user.uid.isNotEmpty)
        .toList();
  }

  Future<void> updateStatistics(
    String uid,
    ProfileStatistics statistics,
  ) async {
    await _users.doc(uid).update({
      'statistics': statistics.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _users.doc(uid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateRoles(
    String uid, {
    required List<String> roles,
    required String activeRole,
  }) async {
    final normalizedRoles = roles.isEmpty ? UserRoles.defaultRoles : roles;
    await _users.doc(uid).update({
      'roles': normalizedRoles,
      'activeRole': UserRoles.normalizeActiveRole(activeRole, normalizedRoles),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateOnboarding(
    String uid, {
    required List<Map<String, dynamic>> teachingSkills,
    required List<Map<String, dynamic>> learningSkills,
    required Map<String, dynamic> location,
    List<String>? roles,
    String? activeRole,
    String? fullName,
    String? bio,
    String? profileImageUrl,
    String? profileImagePublicId,
  }) async {
    final updates = <String, dynamic>{
      'teachingSkills': teachingSkills,
      'learningSkills': learningSkills,
      'location': location,
      'isOnboardingCompleted': true,
      'profileCompletionPercentage': 100,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (roles != null && roles.isNotEmpty) {
      updates['roles'] = roles;
      updates['activeRole'] = UserRoles.normalizeActiveRole(activeRole, roles);
    }
    if (fullName != null && fullName.trim().isNotEmpty) {
      updates['fullName'] = fullName.trim();
    }
    if (bio != null) {
      updates['bio'] = bio;
    }
    if (profileImageUrl != null && profileImageUrl.isNotEmpty) {
      updates['profileImageUrl'] = profileImageUrl;
    }
    if (profileImagePublicId != null && profileImagePublicId.isNotEmpty) {
      updates['profileImagePublicId'] = profileImagePublicId;
    }

    await _users.doc(uid).update(updates);
  }
}
