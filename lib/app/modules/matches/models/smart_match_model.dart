import '../../../data/models/skill_model.dart';
import '../../../data/models/user_model.dart';
import '../../explore/models/explore_models.dart';

class SkillExchangePair {
  const SkillExchangePair({
    required this.youTeach,
    required this.youLearn,
  });

  final SkillModel youTeach;
  final SkillModel youLearn;
}

class MatchScoreBreakdown {
  const MatchScoreBreakdown({
    required this.skillScore,
    required this.locationScore,
    required this.experienceScore,
    required this.availabilityScore,
    required this.ratingScore,
  });

  /// S = Skill compatibility (0..100), weighted 0.40
  final double skillScore;

  /// L = Location compatibility (0..100), weighted 0.20
  final double locationScore;

  /// E = Experience compatibility (0..100), weighted 0.15
  final double experienceScore;

  /// A = Availability compatibility (0..100), weighted 0.15
  final double availabilityScore;

  /// R = Rating & completed sessions score (0..100), weighted 0.10
  final double ratingScore;

  /// Score = 0.40S + 0.20L + 0.15E + 0.15A + 0.10R
  double get totalScore => ((0.40 * skillScore) +
          (0.20 * locationScore) +
          (0.15 * experienceScore) +
          (0.15 * availabilityScore) +
          (0.10 * ratingScore))
      .clamp(0.0, 100.0);

  int get roundedScore => totalScore.round();
}

class SmartMatchResult {
  const SmartMatchResult({
    required this.partner,
    required this.breakdown,
    required this.theyTeachYouWant,
    required this.youTeachTheyWant,
    required this.isPerfectMatch,
    this.primaryPair,
    this.distanceKm,
    this.sameCity = false,
  });

  final UserModel partner;
  final MatchScoreBreakdown breakdown;

  /// Skills partner teaches that currentUser wants to learn.
  final List<SkillModel> theyTeachYouWant;

  /// Skills currentUser teaches that partner wants to learn.
  final List<SkillModel> youTeachTheyWant;

  /// True when BOTH users have complementary skills to exchange.
  final bool isPerfectMatch;

  final SkillExchangePair? primaryPair;
  final double? distanceKm;
  final bool sameCity;

  double get score => breakdown.totalScore;
  int get roundedScore => breakdown.roundedScore;

  String get matchTierLabel {
    if (isPerfectMatch && roundedScore >= 75) return 'Perfect Skill Match';
    if (isPerfectMatch) return 'Mutual Skill Match';
    if (theyTeachYouWant.isNotEmpty) return 'Can Teach You';
    if (youTeachTheyWant.isNotEmpty) return 'Wants to Learn From You';
    return 'Peer Teacher Exchange';
  }

  String get locationLabel {
    if (distanceKm != null) {
      if (distanceKm! < 1) return '< 1 km away';
      return '${distanceKm!.toStringAsFixed(1)} km away';
    }
    if (sameCity && partner.city.isNotEmpty) {
      return 'In ${partner.city}';
    }
    return partner.locationDisplay;
  }
}

/// Computes ranked skill-swap recommendations using:
/// Score = 0.40S + 0.20L + 0.15E + 0.15A + 0.10R (each factor normalized 0..100).
abstract final class SmartMatchingEngine {
  static const Map<String, int> _experienceRank = {
    'beginner': 0,
    'intermediate': 1,
    'advanced': 2,
    'expert': 3,
  };

  static List<SmartMatchResult> recommend({
    required UserModel currentUser,
    required List<UserModel> candidates,
    bool perfectMatchesOnly = false,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final results = <SmartMatchResult>[];

    for (final partner in candidates) {
      if (partner.uid == currentUser.uid) continue;
      if (partner.accountStatus != 'active') continue;
      if (partner.teachingSkills.isEmpty && partner.learningSkills.isEmpty) {
        continue;
      }

      final evaluated = evaluatePair(
        currentUser: currentUser,
        partner: partner,
        now: referenceNow,
      );

      // Only recommend people with at least some skill compatibility (S > 0).
      if (evaluated.breakdown.skillScore <= 0) continue;
      if (perfectMatchesOnly && !evaluated.isPerfectMatch) continue;

      results.add(evaluated);
    }

    results.sort((a, b) {
      if (a.isPerfectMatch != b.isPerfectMatch) {
        return a.isPerfectMatch ? -1 : 1;
      }
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.partner.statistics.averageRating
          .compareTo(a.partner.statistics.averageRating);
    });

    return results;
  }

  static SmartMatchResult evaluatePair({
    required UserModel currentUser,
    required UserModel partner,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final myTeach = currentUser.teachingSkillModels;
    final myLearn = currentUser.learningSkillModels;
    final partnerTeach = partner.teachingSkillModels;
    final partnerLearn = partner.learningSkillModels;

    // 1. S = Skill compatibility (0..100)
    final theyTeachYouWant = <SkillModel>[];
    var bestPartnerToMe = 0.0;
    for (final pTeach in partnerTeach) {
      var bestForThis = 0.0;
      for (final mine in myLearn) {
        final sim = _skillSimilarity(pTeach, mine);
        if (sim > bestForThis) bestForThis = sim;
      }
      if (bestForThis >= 0.45) {
        theyTeachYouWant.add(pTeach);
      }
      if (bestForThis > bestPartnerToMe) bestPartnerToMe = bestForThis;
    }

    final youTeachTheyWant = <SkillModel>[];
    var bestMeToPartner = 0.0;
    for (final mine in myTeach) {
      var bestForThis = 0.0;
      for (final pLearn in partnerLearn) {
        final sim = _skillSimilarity(mine, pLearn);
        if (sim > bestForThis) bestForThis = sim;
      }
      if (bestForThis >= 0.45) {
        youTeachTheyWant.add(mine);
      }
      if (bestForThis > bestMeToPartner) bestMeToPartner = bestForThis;
    }

    final isPerfectMatch =
        theyTeachYouWant.isNotEmpty && youTeachTheyWant.isNotEmpty;

    final isTeacherToTeacherPeer =
        currentUser.isTeacher &&
        !currentUser.isLearner &&
        partner.isTeacher &&
        !partner.isLearner &&
        myTeach.isNotEmpty &&
        partnerTeach.isNotEmpty;

    final double skillScore;
    if (bestPartnerToMe == 0 && bestMeToPartner == 0) {
      skillScore = isTeacherToTeacherPeer ? 40.0 : 0.0;
    } else if (bestPartnerToMe > 0 && bestMeToPartner > 0) {
      final mutualBase = 50.0 * bestPartnerToMe + 50.0 * bestMeToPartner;
      skillScore = mutualBase.clamp(0.0, 100.0);
    } else {
      // One-way match is capped below mutual matches so two-way swaps rank higher.
      final oneWay = bestPartnerToMe > 0 ? bestPartnerToMe : bestMeToPartner;
      skillScore = (50.0 * oneWay).clamp(0.0, 50.0);
    }

    // 2. L = Location compatibility (0..100)
    final myLat = _asDouble(currentUser.location['latitude']);
    final myLng = _asDouble(currentUser.location['longitude']);
    final theirLat = _asDouble(partner.location['latitude']);
    final theirLng = _asDouble(partner.location['longitude']);
    final double? distanceKm = (myLat != null &&
            myLng != null &&
            theirLat != null &&
            theirLng != null)
        ? ExploreEngine.haversineKm(myLat, myLng, theirLat, theirLng)
        : null;

    final sameCity = currentUser.city.isNotEmpty &&
        partner.city.isNotEmpty &&
        currentUser.city.toLowerCase() == partner.city.toLowerCase();
    final sameCountry = currentUser.country.isNotEmpty &&
        partner.country.isNotEmpty &&
        currentUser.country.toLowerCase() == partner.country.toLowerCase();

    final hasOnlineSupport =
        partnerTeach.any((s) => s.teachingMode != 'Offline') ||
            partnerLearn.any((s) => s.teachingMode != 'Offline');

    final double locationScore;
    if (distanceKm != null) {
      if (distanceKm <= 5) {
        locationScore = 100.0;
      } else if (distanceKm <= 15) {
        locationScore = 85.0;
      } else if (distanceKm <= 30) {
        locationScore = 70.0;
      } else if (distanceKm <= 100) {
        locationScore = 50.0;
      } else {
        locationScore = hasOnlineSupport ? 55.0 : 25.0;
      }
    } else if (sameCity && sameCountry) {
      locationScore = 95.0;
    } else if (sameCity) {
      locationScore = 90.0;
    } else if (sameCountry) {
      locationScore = hasOnlineSupport ? 70.0 : 55.0;
    } else {
      locationScore = hasOnlineSupport ? 50.0 : 20.0;
    }

    // 3. E = Experience compatibility (0..100)
    final experienceScore = _computeExperienceScore(
      myLearn: myLearn,
      myTeach: myTeach,
      partnerTeach: partnerTeach,
      partnerLearn: partnerLearn,
    );

    // 4. A = Availability & session-mode compatibility (0..100)
    final availabilityScore = _computeAvailabilityScore(
      myTeach: myTeach,
      myLearn: myLearn,
      partnerTeach: partnerTeach,
      partnerLearn: partnerLearn,
      now: referenceNow,
    );

    // 5. R = Rating & completed sessions score (0..100)
    final ratingScore = _computeRatingScore(partner.statistics);

    final primaryPair = (youTeachTheyWant.isNotEmpty &&
            theyTeachYouWant.isNotEmpty)
        ? SkillExchangePair(
            youTeach: youTeachTheyWant.first,
            youLearn: theyTeachYouWant.first,
          )
        : (myTeach.isNotEmpty && theyTeachYouWant.isNotEmpty)
            ? SkillExchangePair(
                youTeach: myTeach.first,
                youLearn: theyTeachYouWant.first,
              )
            : (youTeachTheyWant.isNotEmpty && partnerTeach.isNotEmpty)
                ? SkillExchangePair(
                    youTeach: youTeachTheyWant.first,
                    youLearn: partnerTeach.first,
                  )
                : (isTeacherToTeacherPeer)
                    ? SkillExchangePair(
                        youTeach: myTeach.first,
                        youLearn: partnerTeach.first,
                      )
                    : null;

    return SmartMatchResult(
      partner: partner,
      breakdown: MatchScoreBreakdown(
        skillScore: skillScore,
        locationScore: locationScore,
        experienceScore: experienceScore,
        availabilityScore: availabilityScore,
        ratingScore: ratingScore,
      ),
      theyTeachYouWant: theyTeachYouWant,
      youTeachTheyWant: youTeachTheyWant,
      isPerfectMatch: isPerfectMatch,
      primaryPair: primaryPair,
      distanceKm: distanceKm,
      sameCity: sameCity,
    );
  }

  /// Returns 1.0 for exact/alias match, 0.85 for substring match, 0.45 for same category, 0.0 otherwise.
  static double _skillSimilarity(SkillModel a, SkillModel b) {
    final nameA = _normalizeSkillName(a.name);
    final nameB = _normalizeSkillName(b.name);
    if (nameA.isEmpty || nameB.isEmpty) return 0.0;
    if (nameA == nameB) return 1.0;
    if (nameA.contains(nameB) || nameB.contains(nameA)) return 0.90;

    final catA = a.category.trim().toLowerCase();
    final catB = b.category.trim().toLowerCase();
    if (catA.isNotEmpty && catA != 'other' && catA == catB) {
      return 0.45;
    }
    return 0.0;
  }

  static String _normalizeSkillName(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\b(development|design|lessons|mentoring)\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static double _computeExperienceScore({
    required List<SkillModel> myLearn,
    required List<SkillModel> myTeach,
    required List<SkillModel> partnerTeach,
    required List<SkillModel> partnerLearn,
  }) {
    final pairScores = <double>[];

    for (final pTeach in partnerTeach) {
      for (final mine in myLearn) {
        if (_skillSimilarity(pTeach, mine) >= 0.45) {
          pairScores.add(_mentorLearnerAlignment(pTeach.experience, mine.experience));
        }
      }
    }

    for (final mine in myTeach) {
      for (final pLearn in partnerLearn) {
        if (_skillSimilarity(mine, pLearn) >= 0.45) {
          pairScores.add(_mentorLearnerAlignment(mine.experience, pLearn.experience));
        }
      }
    }

    if (pairScores.isEmpty) return 65.0;
    final avg = pairScores.reduce((a, b) => a + b) / pairScores.length;
    return avg.clamp(0.0, 100.0);
  }

  static double _mentorLearnerAlignment(
    String mentorLevel,
    String learnerLevel,
  ) {
    final mRank = _experienceRank[mentorLevel.trim().toLowerCase()] ?? 1;
    final lRank = _experienceRank[learnerLevel.trim().toLowerCase()] ?? 0;
    final diff = mRank - lRank;

    if (diff == 1 || diff == 2) return 100.0; // Ideal mentor gap
    if (diff >= 3) return 90.0; // Expert teaching beginner
    if (diff == 0) return 85.0; // Peer-level exchange
    return 50.0; // Mentor currently below learner's stated level
  }

  static double _computeAvailabilityScore({
    required List<SkillModel> myTeach,
    required List<SkillModel> myLearn,
    required List<SkillModel> partnerTeach,
    required List<SkillModel> partnerLearn,
    required DateTime now,
  }) {
    final mySkills = [...myTeach, ...myLearn];
    final partnerSkills = [...partnerTeach, ...partnerLearn];
    if (mySkills.isEmpty || partnerSkills.isEmpty) return 60.0;

    var bestAvailability = 35.0;
    var bestMode = 30.0;

    for (final mine in mySkills) {
      for (final theirs in partnerSkills) {
        final availScore = _availabilityPairScore(
          mine.availability,
          theirs.availability,
          now,
        );
        if (availScore > bestAvailability) bestAvailability = availScore;

        final modeScore = _modePairScore(
          mine.teachingMode,
          theirs.teachingMode,
        );
        if (modeScore > bestMode) bestMode = modeScore;
      }
    }

    return ((bestAvailability * 0.70) + (bestMode * 0.30)).clamp(0.0, 100.0);
  }

  static double _availabilityPairScore(String a, String b, DateTime now) {
    final normA = a.trim().toLowerCase();
    final normB = b.trim().toLowerCase();
    if (normA == 'flexible' || normB == 'flexible' || normA == normB) {
      return 100.0;
    }
    if (normA.contains(normB) || normB.contains(normA)) {
      return 90.0;
    }

    final isWeekend =
        now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;
    if ((normA == 'today' || normB == 'today')) {
      final other = normA == 'today' ? normB : normA;
      if (isWeekend && other.contains('weekend')) return 85.0;
      if (!isWeekend && other.contains('weekday')) return 85.0;
    }
    if ((normA == 'evenings' && normB == 'weekdays') ||
        (normB == 'evenings' && normA == 'weekdays')) {
      return 80.0;
    }
    return 40.0;
  }

  static double _modePairScore(String modeA, String modeB) {
    final a = modeA.trim().toLowerCase();
    final b = modeB.trim().toLowerCase();
    if (a == 'both' || b == 'both' || a == b) return 100.0;
    return 20.0; // Online-only vs Offline-only
  }

  static double _computeRatingScore(ProfileStatistics stats) {
    if (stats.ratingCount == 0 && stats.totalSessionsCompleted == 0) {
      return 55.0; // Fair neutral baseline for new members
    }
    final ratingPart = (stats.averageRating.clamp(0.0, 5.0) / 5.0) * 75.0;
    final sessionsPart =
        (stats.totalSessionsCompleted.clamp(0, 20) / 20.0) * 25.0;
    return (ratingPart + sessionsPart).clamp(0.0, 100.0);
  }

  static double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
