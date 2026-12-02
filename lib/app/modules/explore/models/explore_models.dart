import 'dart:math' as math;

import '../../../data/models/skill_model.dart';
import '../../../data/models/user_model.dart';

enum ExploreSortOption {
  bestMatch('Best match'),
  nearest('Nearest'),
  highestRated('Highest rated'),
  recentlyJoined('Recently joined');

  const ExploreSortOption(this.label);
  final String label;
}

class ExploreFilterState {
  const ExploreFilterState({
    this.distanceKm,
    this.minRating,
    this.experience,
    this.sessionType,
    this.availability,
    this.category,
  });

  final double? distanceKm; // 1, 5, 10, 25
  final double? minRating; // 3.0, 4.0, 4.5
  final String? experience; // Beginner, Intermediate, Expert (or Advanced)
  final String? sessionType; // Online, Offline
  final String? availability; // Today, Tomorrow, Weekends
  final String? category; // Programming, Design, Music, etc.

  static const List<double> distanceOptions = [1, 5, 10, 25];
  static const List<double> ratingOptions = [3.0, 4.0, 4.5];
  static const List<String> experienceOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];
  static const List<String> sessionTypeOptions = ['Online', 'Offline'];
  static const List<String> availabilityOptions = [
    'Today',
    'Tomorrow',
    'Weekends',
  ];

  int get activeCount {
    var count = 0;
    if (distanceKm != null) count++;
    if (minRating != null) count++;
    if (experience != null && experience!.isNotEmpty) count++;
    if (sessionType != null && sessionType!.isNotEmpty) count++;
    if (availability != null && availability!.isNotEmpty) count++;
    if (category != null && category!.isNotEmpty && category != 'All') count++;
    return count;
  }

  bool get hasActiveFilters => activeCount > 0;

  ExploreFilterState copyWith({
    double? distanceKm,
    bool clearDistance = false,
    double? minRating,
    bool clearMinRating = false,
    String? experience,
    bool clearExperience = false,
    String? sessionType,
    bool clearSessionType = false,
    String? availability,
    bool clearAvailability = false,
    String? category,
    bool clearCategory = false,
  }) {
    return ExploreFilterState(
      distanceKm: clearDistance ? null : (distanceKm ?? this.distanceKm),
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      experience: clearExperience ? null : (experience ?? this.experience),
      sessionType: clearSessionType ? null : (sessionType ?? this.sessionType),
      availability:
          clearAvailability ? null : (availability ?? this.availability),
      category: clearCategory ? null : (category ?? this.category),
    );
  }
}

class ParsedExploreQuery {
  const ParsedExploreQuery({
    required this.raw,
    required this.terms,
    required this.nearMe,
    this.sessionTypeHint,
  });

  final String raw;
  final List<String> terms;
  final bool nearMe;
  final String? sessionTypeHint;

  bool get isEmpty => terms.isEmpty && !nearMe && sessionTypeHint == null;
}

abstract final class ExploreQueryParser {
  static const Set<String> _stopWords = {
    'people',
    'person',
    'teaching',
    'teach',
    'teaches',
    'learning',
    'learn',
    'developers',
    'developer',
    'designers',
    'designer',
    'mentors',
    'mentor',
    'tutors',
    'tutor',
    'lessons',
    'lesson',
    'classes',
    'class',
    'sessions',
    'session',
    'near',
    'me',
    'nearby',
    'with',
    'for',
    'who',
    'can',
    'in',
    'on',
  };

  static ParsedExploreQuery parse(String input) {
    final lower = input.trim().toLowerCase();
    if (lower.isEmpty) {
      return const ParsedExploreQuery(raw: '', terms: [], nearMe: false);
    }

    final nearMe = lower.contains('near me') || lower.contains('nearby');
    String? sessionHint;
    if (RegExp(r'\bonline\b').hasMatch(lower)) {
      sessionHint = 'Online';
    } else if (RegExp(r'\boffline\b').hasMatch(lower)) {
      sessionHint = 'Offline';
    }

    final cleaned = lower
        .replaceAll('near me', ' ')
        .replaceAll(RegExp(r'\bonline\b'), ' ')
        .replaceAll(RegExp(r'\boffline\b'), ' ');

    final tokens = cleaned
        .split(RegExp(r'[\s,]+'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty && !_stopWords.contains(t))
        .toList();

    return ParsedExploreQuery(
      raw: input.trim(),
      terms: tokens,
      nearMe: nearMe,
      sessionTypeHint: sessionHint,
    );
  }
}

class ExploreCandidate {
  const ExploreCandidate({
    required this.user,
    required this.teachingSkills,
    required this.learningSkills,
    required this.matchedWantToLearn,
    required this.matchedCanTeachBack,
    required this.sameCity,
    required this.matchScore,
    this.distanceKm,
  });

  final UserModel user;
  final List<SkillModel> teachingSkills;
  final List<SkillModel> learningSkills;
  final List<String> matchedWantToLearn;
  final List<String> matchedCanTeachBack;
  final bool sameCity;
  final double matchScore;
  final double? distanceKm;

  bool get isReciprocalMatch =>
      matchedWantToLearn.isNotEmpty && matchedCanTeachBack.isNotEmpty;

  String get distanceLabel {
    if (distanceKm != null) {
      if (distanceKm! < 1) {
        return '< 1 km away';
      }
      return '${distanceKm!.toStringAsFixed(1)} km away';
    }
    if (sameCity && user.city.isNotEmpty) {
      return 'In ${user.city}';
    }
    return user.locationDisplay;
  }
}

abstract final class ExploreEngine {
  static List<ExploreCandidate> discover({
    required List<UserModel> allUsers,
    UserModel? currentUser,
    String query = '',
    ExploreFilterState filters = const ExploreFilterState(),
    ExploreSortOption sort = ExploreSortOption.bestMatch,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final parsedQuery = ExploreQueryParser.parse(query);
    final currentUid = currentUser?.uid ?? '';
    final myLearningNames = (currentUser?.learningSkillModels ?? const [])
        .map((s) => s.name.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();
    final myTeachingNames = (currentUser?.teachingSkillModels ?? const [])
        .map((s) => s.name.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();

    final myLat = _asDouble(currentUser?.location['latitude']);
    final myLng = _asDouble(currentUser?.location['longitude']);
    final myCity = (currentUser?.city ?? '').toLowerCase();
    final myCountry = (currentUser?.country ?? '').toLowerCase();

    final candidates = <ExploreCandidate>[];

    for (final user in allUsers) {
      if (currentUid.isNotEmpty && user.uid == currentUid) continue;
      if (user.accountStatus != 'active') continue;

      final teachSkills = user.teachingSkillModels;
      final learnSkills = user.learningSkillModels;
      if (teachSkills.isEmpty && learnSkills.isEmpty) continue;

      final theirLat = _asDouble(user.location['latitude']);
      final theirLng = _asDouble(user.location['longitude']);
      final double? distanceKm = (myLat != null &&
              myLng != null &&
              theirLat != null &&
              theirLng != null)
          ? haversineKm(myLat, myLng, theirLat, theirLng)
          : null;

      final sameCity = myCity.isNotEmpty &&
          user.city.toLowerCase() == myCity &&
          (myCountry.isEmpty || user.country.toLowerCase() == myCountry);

      // 1. Distance filter
      if (filters.distanceKm != null) {
        if (distanceKm != null) {
          if (distanceKm > filters.distanceKm!) continue;
        } else if (!sameCity) {
          continue;
        }
      }

      // 2. Rating filter
      if (filters.minRating != null) {
        if (user.statistics.averageRating < filters.minRating!) continue;
      }

      // 3. Skill-level filters (a candidate passes if at least one teaching
      // skill — or learning skill if user has no teaching skills — satisfies
      // the active category/experience/sessionType/availability filters).
      final searchableSkills =
          teachSkills.isNotEmpty ? teachSkills : learnSkills;
      final matchingSkill = searchableSkills.where((skill) {
        if (filters.category != null &&
            filters.category!.isNotEmpty &&
            filters.category != 'All' &&
            skill.category.toLowerCase() != filters.category!.toLowerCase()) {
          return false;
        }
        if (filters.experience != null &&
            filters.experience!.isNotEmpty &&
            skill.experience.toLowerCase() !=
                filters.experience!.toLowerCase()) {
          return false;
        }
        final effectiveSessionType =
            filters.sessionType ?? parsedQuery.sessionTypeHint;
        if (effectiveSessionType != null &&
            effectiveSessionType.isNotEmpty &&
            !_matchesSessionType(skill.teachingMode, effectiveSessionType)) {
          return false;
        }
        if (filters.availability != null &&
            filters.availability!.isNotEmpty &&
            !_matchesAvailability(
              skill.availability,
              filters.availability!,
              referenceNow,
            )) {
          return false;
        }
        return true;
      }).toList();

      if (_hasSkillLevelFilter(filters, parsedQuery) && matchingSkill.isEmpty) {
        continue;
      }

      // 4. Search query matching
      if (parsedQuery.nearMe &&
          distanceKm == null &&
          !sameCity &&
          myCity.isNotEmpty) {
        continue;
      }

      if (parsedQuery.terms.isNotEmpty &&
          !_matchesQueryTerms(user, searchableSkills, parsedQuery.terms)) {
        continue;
      }

      // 5. Compute personalized match signals & score
      final matchedWantToLearn = teachSkills
          .where((s) => myLearningNames.contains(s.name.toLowerCase()))
          .map((s) => s.name)
          .toList();
      final matchedCanTeachBack = learnSkills
          .where((s) => myTeachingNames.contains(s.name.toLowerCase()))
          .map((s) => s.name)
          .toList();

      final score = _computeMatchScore(
        user: user,
        matchedWantToLearn: matchedWantToLearn,
        matchedCanTeachBack: matchedCanTeachBack,
        sameCity: sameCity,
        distanceKm: distanceKm,
        parsedQuery: parsedQuery,
      );

      candidates.add(
        ExploreCandidate(
          user: user,
          teachingSkills: teachSkills,
          learningSkills: learnSkills,
          matchedWantToLearn: matchedWantToLearn,
          matchedCanTeachBack: matchedCanTeachBack,
          sameCity: sameCity,
          matchScore: score,
          distanceKm: distanceKm,
        ),
      );
    }

    final effectiveSort = parsedQuery.nearMe && sort == ExploreSortOption.bestMatch
        ? ExploreSortOption.nearest
        : sort;

    candidates.sort((a, b) => _compareCandidates(a, b, effectiveSort));
    return candidates;
  }

  static bool _hasSkillLevelFilter(
    ExploreFilterState filters,
    ParsedExploreQuery parsedQuery,
  ) {
    return (filters.category != null &&
            filters.category!.isNotEmpty &&
            filters.category != 'All') ||
        (filters.experience != null && filters.experience!.isNotEmpty) ||
        (filters.sessionType != null && filters.sessionType!.isNotEmpty) ||
        (filters.availability != null && filters.availability!.isNotEmpty) ||
        parsedQuery.sessionTypeHint != null;
  }

  static bool _matchesSessionType(String skillMode, String targetMode) {
    final normalizedSkill = skillMode.trim().toLowerCase();
    final normalizedTarget = targetMode.trim().toLowerCase();
    if (normalizedSkill == 'both') return true;
    return normalizedSkill == normalizedTarget;
  }

  static bool _matchesAvailability(
    String skillAvailability,
    String filterAvailability,
    DateTime now,
  ) {
    final skillAvail = skillAvailability.trim().toLowerCase();
    final filterAvail = filterAvailability.trim().toLowerCase();

    if (skillAvail == 'flexible' || skillAvail == filterAvail) return true;
    if (skillAvail.contains(filterAvail)) return true;

    if (filterAvail == 'today') {
      final isWeekend = now.weekday == DateTime.saturday ||
          now.weekday == DateTime.sunday;
      return isWeekend
          ? skillAvail.contains('weekend')
          : skillAvail.contains('weekday') ||
              skillAvail.contains('morning') ||
              skillAvail.contains('evening');
    }

    if (filterAvail == 'tomorrow') {
      final tomorrow = now.add(const Duration(days: 1));
      final isTomorrowWeekend = tomorrow.weekday == DateTime.saturday ||
          tomorrow.weekday == DateTime.sunday;
      return isTomorrowWeekend
          ? skillAvail.contains('weekend')
          : skillAvail.contains('weekday') ||
              skillAvail.contains('morning') ||
              skillAvail.contains('evening');
    }

    return false;
  }

  static bool _matchesQueryTerms(
    UserModel user,
    List<SkillModel> skills,
    List<String> terms,
  ) {
    final haystackParts = <String>[
      user.fullName,
      user.bio,
      user.city,
      user.country,
      for (final skill in skills) ...[
        skill.name,
        skill.category,
        skill.description,
        skill.experience,
        skill.availability,
        skill.teachingMode,
      ],
    ];
    final haystack = haystackParts.join(' ').toLowerCase();
    return terms.every(haystack.contains);
  }

  static double _computeMatchScore({
    required UserModel user,
    required List<String> matchedWantToLearn,
    required List<String> matchedCanTeachBack,
    required bool sameCity,
    required double? distanceKm,
    required ParsedExploreQuery parsedQuery,
  }) {
    var score = 0.0;
    score += matchedWantToLearn.length * 35.0;
    score += matchedCanTeachBack.length * 25.0;
    if (matchedWantToLearn.isNotEmpty && matchedCanTeachBack.isNotEmpty) {
      score += 20.0; // Reciprocal swap bonus
    }
    score += user.statistics.averageRating * 6.0;
    if (sameCity) score += 12.0;
    if (distanceKm != null) {
      score += (25.0 - distanceKm.clamp(0.0, 25.0)) * 0.6;
    }
    if (parsedQuery.terms.isNotEmpty) {
      score += 10.0;
    }
    return score;
  }

  static int _compareCandidates(
    ExploreCandidate a,
    ExploreCandidate b,
    ExploreSortOption sort,
  ) {
    switch (sort) {
      case ExploreSortOption.bestMatch:
        final byScore = b.matchScore.compareTo(a.matchScore);
        if (byScore != 0) return byScore;
        return b.user.statistics.averageRating
            .compareTo(a.user.statistics.averageRating);

      case ExploreSortOption.nearest:
        final distA = a.distanceKm ?? (a.sameCity ? 0.5 : 999999.0);
        final distB = b.distanceKm ?? (b.sameCity ? 0.5 : 999999.0);
        final byDist = distA.compareTo(distB);
        if (byDist != 0) return byDist;
        return b.matchScore.compareTo(a.matchScore);

      case ExploreSortOption.highestRated:
        final byRating = b.user.statistics.averageRating
            .compareTo(a.user.statistics.averageRating);
        if (byRating != 0) return byRating;
        return b.user.statistics.ratingCount
            .compareTo(a.user.statistics.ratingCount);

      case ExploreSortOption.recentlyJoined:
        final dateA = a.user.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final dateB = b.user.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byDate = dateB.compareTo(dateA);
        if (byDate != 0) return byDate;
        return b.matchScore.compareTo(a.matchScore);
    }
  }

  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
