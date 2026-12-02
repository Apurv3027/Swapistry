import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/constants/skill_catalog.dart';
import '../../core/theme/app_colors.dart';
import '../models/skill_model.dart';

class SkillRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _categories =>
      _firestore.collection('skill_categories');

  CollectionReference<Map<String, dynamic>> get _catalog =>
      _firestore.collection('skills_catalog');

  CollectionReference<Map<String, dynamic>> get _skillSuggestions =>
      _firestore.collection('skill_suggestions');

  Future<void> updateTeachingSkills(String uid, List<SkillModel> skills) async {
    await _users.doc(uid).update({
      'teachingSkills': skills.map((s) => s.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateLearningSkills(String uid, List<SkillModel> skills) async {
    await _users.doc(uid).update({
      'learningSkills': skills.map((s) => s.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Atomically inserts or updates a single skill in `users/{uid}` via a
  /// Firestore transaction so concurrent updates never clobber other fields.
  Future<List<SkillModel>> upsertUserSkill(
    String uid, {
    required SkillModel skill,
    required bool isTeaching,
    required bool isEditing,
  }) async {
    final fieldName = isTeaching ? 'teachingSkills' : 'learningSkills';
    final userRef = _users.doc(uid);

    return _firestore.runTransaction<List<SkillModel>>((transaction) async {
      final snapshot = await transaction.get(userRef);
      final data = snapshot.data() ?? <String, dynamic>{};
      final rawList = (data[fieldName] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => SkillModel.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      if (isEditing) {
        final index = rawList.indexWhere(
          (item) =>
              item.id == skill.id ||
              item.name.toLowerCase() == skill.name.trim().toLowerCase(),
        );
        if (index >= 0) {
          rawList[index] = skill;
        } else {
          rawList.add(skill);
        }
      } else {
        rawList.add(skill);
      }

      transaction.update(userRef, {
        fieldName: rawList.map((s) => s.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return rawList;
    });
  }

  /// Atomically removes a skill from `users/{uid}`.
  Future<List<SkillModel>> deleteUserSkill(
    String uid, {
    required SkillModel skill,
    required bool isTeaching,
  }) async {
    final fieldName = isTeaching ? 'teachingSkills' : 'learningSkills';
    final userRef = _users.doc(uid);

    return _firestore.runTransaction<List<SkillModel>>((transaction) async {
      final snapshot = await transaction.get(userRef);
      final data = snapshot.data() ?? <String, dynamic>{};
      final rawList = (data[fieldName] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => SkillModel.fromMap(Map<String, dynamic>.from(item)))
          .where(
            (item) =>
                item.id != skill.id &&
                item.name.toLowerCase() != skill.name.trim().toLowerCase(),
          )
          .toList();

      transaction.update(userRef, {
        fieldName: rawList.map((s) => s.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return rawList;
    });
  }

  /// Streams dynamic categories from Firestore `skill_categories`,
  /// seeding defaults when empty (if writable) and falling back cleanly.
  Stream<List<SkillCategoryInfo>> watchCategories() async* {
    yield SkillCatalog.categories;
    try {
      await _seedDefaultCategoriesIfEmpty();
      if (!await _canReadCollection(_categories)) return;

      yield* _categories.snapshots().map((snapshot) {
        if (snapshot.docs.isEmpty) {
          return SkillCatalog.categories;
        }
        final docs = snapshot.docs.toList()
          ..sort((a, b) {
            final orderA = (a.data()['order'] as num?)?.toInt() ?? 999;
            final orderB = (b.data()['order'] as num?)?.toInt() ?? 999;
            return orderA.compareTo(orderB);
          });

        final parsed = docs.map((doc) {
          final data = doc.data();
          final name = (data['name'] as String? ?? '').trim();
          final fallback = SkillCatalog.categoryInfo(name);
          return SkillCategoryInfo(
            name: name.isNotEmpty ? name : (fallback?.name ?? 'Other'),
            tagline: (data['tagline'] as String? ?? '').trim().isNotEmpty
                ? (data['tagline'] as String).trim()
                : (fallback?.tagline ?? ''),
            icon: fallback?.icon ?? Icons.category_outlined,
            color: fallback?.color ?? AppColors.royalPlum,
            sampleSkills: List<String>.from(
              data['sampleSkills'] ?? fallback?.sampleSkills ?? const [],
            ),
          );
        }).where((cat) => cat.name.isNotEmpty).toList();

        return parsed.isEmpty ? SkillCatalog.categories : parsed;
      });
    } catch (_) {
      yield SkillCatalog.categories;
    }
  }

  /// Streams dynamic catalog items from Firestore `skills_catalog`,
  /// seeding defaults when empty (if writable) and falling back cleanly.
  Stream<List<CatalogSkillItem>> watchCatalogSkills() async* {
    yield SkillCatalog.items;
    try {
      await _seedDefaultCatalogIfEmpty();
      if (!await _canReadCollection(_catalog)) return;

      yield* _catalog.snapshots().map((snapshot) {
        if (snapshot.docs.isEmpty) {
          return SkillCatalog.items;
        }
        final parsed = snapshot.docs.map((doc) {
          final data = doc.data();
          final name = (data['name'] as String? ?? '').trim();
          final category = (data['category'] as String? ?? 'Other').trim();
          final visual = SkillCatalog.visualFor(name);
          return CatalogSkillItem(
            name: name,
            category: category.isNotEmpty ? category : 'Other',
            defaultDescription:
                (data['defaultDescription'] as String? ?? '').trim(),
            icon: visual.icon,
          );
        }).where((item) => item.name.isNotEmpty).toList();

        return parsed.isEmpty ? SkillCatalog.items : parsed;
      });
    } catch (_) {
      yield SkillCatalog.items;
    }
  }

  Stream<List<SkillSuggestionModel>> watchCommunitySuggestions() async* {
    if (!await _canReadCollection(_skillSuggestions)) {
      yield const [];
      return;
    }

    yield* _skillSuggestions
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return SkillSuggestionModel(
              name: (data['name'] as String? ?? '').trim(),
              category: (data['category'] as String? ?? 'Other').trim(),
              suggestedByUid: (data['suggestedByUid'] as String? ?? '').trim(),
              description: (data['description'] as String? ?? '').trim(),
            );
          }).where((item) => item.name.isNotEmpty).toList(),
        );
  }

  Future<bool> _canReadCollection(
    CollectionReference<Map<String, dynamic>> ref,
  ) async {
    try {
      await ref.limit(1).get();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Submits a community skill suggestion to `skill_suggestions`.
  /// Returns `true` if persisted remotely, or `false` if unavailable/offline
  /// so the caller can still apply the skill on the user's profile.
  Future<bool> submitSkillSuggestion(SkillSuggestionModel suggestion) async {
    try {
      await _skillSuggestions.add({
        ...suggestion.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<SkillSuggestionModel>> getCommunitySuggestions() async {
    try {
      final snapshot = await _skillSuggestions
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return SkillSuggestionModel(
          name: (data['name'] as String? ?? '').trim(),
          category: (data['category'] as String? ?? 'Other').trim(),
          suggestedByUid: (data['suggestedByUid'] as String? ?? '').trim(),
          description: (data['description'] as String? ?? '').trim(),
        );
      }).where((item) => item.name.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _seedDefaultCategoriesIfEmpty() async {
    try {
      final existing = await _categories.limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final batch = _firestore.batch();
      for (var i = 0; i < SkillCatalog.categories.length; i++) {
        final cat = SkillCatalog.categories[i];
        final docId = cat.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
        batch.set(_categories.doc(docId), {
          'name': cat.name,
          'tagline': cat.tagline,
          'sampleSkills': cat.sampleSkills,
          'order': i,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (_) {
      // Non-fatal: fallback to local SkillCatalog.categories if rules restrict writes.
    }
  }

  Future<void> _seedDefaultCatalogIfEmpty() async {
    try {
      final existing = await _catalog.limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final batch = _firestore.batch();
      for (final item in SkillCatalog.items) {
        final docId =
            item.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
        batch.set(_catalog.doc(docId), {
          'name': item.name,
          'category': item.category,
          'defaultDescription': item.defaultDescription,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (_) {
      // Non-fatal: fallback to local SkillCatalog.items if rules restrict writes.
    }
  }
}
