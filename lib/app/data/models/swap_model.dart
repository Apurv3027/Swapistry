import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class SwapStatus {
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String scheduled = 'scheduled';
  static const String inProgress = 'in_progress';
  static const String completed = 'completed';
  static const String rejected = 'rejected';
  static const String cancelled = 'cancelled';
  static const String disputed = 'disputed';

  // Legacy status strings tolerated for existing Firestore documents/tests.
  static const String active = 'active';
  static const String declined = 'declined';

  static const List<String> all = [
    pending,
    accepted,
    scheduled,
    inProgress,
    completed,
    rejected,
    cancelled,
    disputed,
    active,
    declined,
  ];

  static const List<String> canonical = [
    pending,
    accepted,
    scheduled,
    inProgress,
    completed,
    rejected,
    cancelled,
    disputed,
  ];

  static String normalize(String status) {
    final lower = status.trim().toLowerCase();
    if (lower == active) return accepted;
    if (lower == declined) return rejected;
    return lower;
  }

  static String labelFor(String status) {
    switch (normalize(status)) {
      case pending:
        return 'Pending';
      case accepted:
        return 'Accepted';
      case scheduled:
        return 'Scheduled';
      case inProgress:
        return 'In Progress';
      case completed:
        return 'Completed';
      case rejected:
        return 'Rejected';
      case cancelled:
        return 'Cancelled';
      case disputed:
        return 'Disputed';
      default:
        return 'Pending';
    }
  }

  static String meaningFor(String status) {
    switch (normalize(status)) {
      case pending:
        return 'Waiting for response';
      case accepted:
        return 'Both users agreed';
      case scheduled:
        return 'Session date confirmed';
      case inProgress:
        return 'Learning session started';
      case completed:
        return 'Both sides completed';
      case rejected:
        return 'Request declined';
      case cancelled:
        return 'Swap cancelled';
      case disputed:
        return 'User raised an issue';
      default:
        return 'Waiting for response';
    }
  }
}

abstract final class SwapExchangeTypes {
  static const String direct = 'Direct exchange';
  static const String project = 'Collaborative project';
  static const String mentoring = 'Guided mentoring';

  static const List<String> all = [
    direct,
    project,
    mentoring,
  ];
}

abstract final class SwapDurations {
  static const List<String> options = [
    '30 mins',
    '1 hour',
    '1.5 hours',
    '2 hours',
    '3 hours',
  ];

  static double parseHours(String duration) {
    final lower = duration.trim().toLowerCase();
    if (lower.contains('30')) return 0.5;
    if (lower.contains('1.5')) return 1.5;
    if (lower.contains('2')) return 2.0;
    if (lower.contains('3')) return 3.0;
    return 1.0;
  }
}

abstract final class SwapSessionModes {
  static const String online = 'Online';
  static const String offline = 'Offline';
  static const String both = 'Both';

  static const List<String> all = [
    online,
    offline,
    both,
  ];
}

class SwapHistoryEntry {
  const SwapHistoryEntry({
    required this.status,
    required this.actorUid,
    this.note = '',
    this.timestamp,
  });

  final String status;
  final String actorUid;
  final String note;
  final DateTime? timestamp;

  Map<String, dynamic> toMap() {
    final trimmedNote = note.trim();
    return {
      'status': status,
      'actorUid': actorUid,
      'note': trimmedNote.length > 600
          ? trimmedNote.substring(0, 600)
          : trimmedNote,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : Timestamp.now(),
    };
  }

  factory SwapHistoryEntry.fromMap(Map<String, dynamic> map) {
    final rawTs = map['timestamp'];
    return SwapHistoryEntry(
      status: (map['status'] ?? SwapStatus.pending).toString(),
      actorUid: (map['actorUid'] ?? '').toString(),
      note: (map['note'] ?? '').toString(),
      timestamp: rawTs is Timestamp
          ? rawTs.toDate()
          : rawTs is DateTime
              ? rawTs
              : null,
    );
  }
}

class SwapModel {
  const SwapModel({
    required this.id,
    required this.requesterUid,
    required this.recipientUid,
    required this.participants,
    required this.requesterName,
    this.requesterPhotoUrl = '',
    required this.recipientName,
    this.recipientPhotoUrl = '',
    required this.requesterOffersSkill,
    required this.recipientOffersSkill,
    required this.matchScore,
    this.sessionDuration = '2 hours',
    this.exchangeType = SwapExchangeTypes.direct,
    this.sessionMode = SwapSessionModes.online,
    this.meetingNote = '',
    this.message = '',
    this.requesterAccepted = true,
    this.recipientAccepted = false,
    this.requesterCompleted = false,
    this.recipientCompleted = false,
    this.status = SwapStatus.pending,
    this.disputedByUid = '',
    this.disputeReason = '',
    this.scheduledAt,
    this.startedAt,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.activatedAt,
    this.statusHistory = const [],
  });

  final String id;
  final String requesterUid;
  final String recipientUid;
  final List<String> participants;
  final String requesterName;
  final String requesterPhotoUrl;
  final String recipientName;
  final String recipientPhotoUrl;
  final String requesterOffersSkill;
  final String recipientOffersSkill;
  final double matchScore;
  final String sessionDuration;
  final String exchangeType;
  final String sessionMode;
  final String meetingNote;
  final String message;
  final bool requesterAccepted;
  final bool recipientAccepted;
  final bool requesterCompleted;
  final bool recipientCompleted;
  final String status;
  final String disputedByUid;
  final String disputeReason;
  final DateTime? scheduledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? activatedAt;
  final List<SwapHistoryEntry> statusHistory;

  String get normalizedStatus => SwapStatus.normalize(status);
  String get statusLabel => SwapStatus.labelFor(status);
  String get statusMeaning => SwapStatus.meaningFor(status);

  /// A swap is only active once BOTH users have accepted it.
  bool get isBothAccepted => requesterAccepted && recipientAccepted;
  bool get isBothCompleted => requesterCompleted && recipientCompleted;

  bool get isPending => normalizedStatus == SwapStatus.pending;
  bool get isAccepted => normalizedStatus == SwapStatus.accepted;
  bool get isScheduled => normalizedStatus == SwapStatus.scheduled;
  bool get isInProgress => normalizedStatus == SwapStatus.inProgress;
  bool get isCompleted =>
      normalizedStatus == SwapStatus.completed && isBothCompleted;
  bool get isRejected => normalizedStatus == SwapStatus.rejected;
  bool get isCancelled => normalizedStatus == SwapStatus.cancelled;
  bool get isDisputed => normalizedStatus == SwapStatus.disputed;

  /// True for swaps currently ongoing after mutual acceptance.
  bool get isConfirmedActive =>
      isBothAccepted &&
      (normalizedStatus == SwapStatus.accepted ||
          normalizedStatus == SwapStatus.scheduled ||
          normalizedStatus == SwapStatus.inProgress);

  bool get isOpenLifecycle => isPending || isConfirmedActive;

  bool get isHistoryItem =>
      normalizedStatus == SwapStatus.completed ||
      normalizedStatus == SwapStatus.rejected ||
      normalizedStatus == SwapStatus.cancelled ||
      normalizedStatus == SwapStatus.disputed;

  bool get isOneWayMentorship =>
      requesterOffersSkill.trim().isEmpty != recipientOffersSkill.trim().isEmpty;
  bool get isTwoWaySwap =>
      requesterOffersSkill.trim().isNotEmpty &&
      recipientOffersSkill.trim().isNotEmpty;

  bool canUserTeachInSwap(String uid) => skillYouTeach(uid).trim().isNotEmpty;
  bool canUserLearnInSwap(String uid) => skillYouLearn(uid).trim().isNotEmpty;

  bool isIncomingFor(String uid) => isPending && recipientUid == uid;
  bool isOutgoingFor(String uid) => isPending && requesterUid == uid;

  bool hasUserMarkedCompleted(String uid) {
    if (uid == requesterUid) return requesterCompleted;
    if (uid == recipientUid) return recipientCompleted;
    return false;
  }

  bool hasPartnerMarkedCompleted(String uid) {
    if (uid == requesterUid) return recipientCompleted;
    if (uid == recipientUid) return requesterCompleted;
    return false;
  }

  String partnerUid(String myUid) =>
      myUid == requesterUid ? recipientUid : requesterUid;

  String partnerName(String myUid) =>
      myUid == requesterUid ? recipientName : requesterName;

  String partnerPhotoUrl(String myUid) =>
      myUid == requesterUid ? recipientPhotoUrl : requesterPhotoUrl;

  String skillYouTeach(String myUid) =>
      myUid == requesterUid ? requesterOffersSkill : recipientOffersSkill;

  String skillYouLearn(String myUid) =>
      myUid == requesterUid ? recipientOffersSkill : requesterOffersSkill;

  String displayTeachLabel(String myUid) {
    final skill = skillYouTeach(myUid).trim();
    return skill.isNotEmpty ? skill : 'Learner Only';
  }

  String displayLearnLabel(String myUid) {
    final skill = skillYouLearn(myUid).trim();
    return skill.isNotEmpty ? skill : 'Teacher Only';
  }

  String exchangeHeadline(String myUid) {
    final teach = skillYouTeach(myUid).trim();
    final learn = skillYouLearn(myUid).trim();
    if (teach.isNotEmpty && learn.isNotEmpty) {
      return 'You teach $teach · Learn $learn';
    }
    if (teach.isNotEmpty) {
      return 'You teach $teach (Mentorship)';
    }
    if (learn.isNotEmpty) {
      return '${partnerName(myUid)} teaches $learn';
    }
    return 'Skill Session';
  }

  String scheduleRequestDraftMessage(String myUid) {
    final partner = partnerName(myUid).trim();
    final greetingName = partner.isNotEmpty ? partner : 'there';
    final skill = skillYouLearn(myUid).trim().isNotEmpty
        ? skillYouLearn(myUid).trim()
        : (skillYouTeach(myUid).trim().isNotEmpty
            ? skillYouTeach(myUid).trim()
            : 'skill swap');

    if (isScheduled) {
      final dt = scheduledAt;
      final dateInfo = dt != null
          ? ' (currently ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')})'
          : '';
      return 'Hi $greetingName, could we please reschedule our $skill session$dateInfo? Let me know what time works best for you.';
    }

    return 'Hi $greetingName, our $skill swap ($sessionDuration, $sessionMode) is accepted! Could you please schedule a session time and share the meeting details?';
  }

  Map<String, dynamic> toCreateMap() {
    final trimmedDuration = sessionDuration.trim();
    final trimmedExchange = exchangeType.trim();
    final trimmedMode = sessionMode.trim();
    return {
      'requesterUid': requesterUid,
      'recipientUid': recipientUid,
      'participants': [requesterUid, recipientUid],
      'requesterName': requesterName,
      'requesterPhotoUrl': requesterPhotoUrl,
      'recipientName': recipientName,
      'recipientPhotoUrl': recipientPhotoUrl,
      'requesterOffersSkill': requesterOffersSkill,
      'recipientOffersSkill': recipientOffersSkill,
      'matchScore': matchScore,
      'sessionDuration': trimmedDuration.isNotEmpty ? trimmedDuration : '2 hours',
      'exchangeType':
          trimmedExchange.isNotEmpty ? trimmedExchange : SwapExchangeTypes.direct,
      'sessionMode': trimmedMode.isNotEmpty ? trimmedMode : SwapSessionModes.online,
      'meetingNote': meetingNote.trim(),
      'message': message.trim(),
      'requesterAccepted': true,
      'recipientAccepted': false,
      'requesterCompleted': false,
      'recipientCompleted': false,
      'status': SwapStatus.pending,
      'disputedByUid': '',
      'disputeReason': '',
      'statusHistory': [
        SwapHistoryEntry(
          status: SwapStatus.pending,
          actorUid: requesterUid,
          note: 'Created swap request',
        ).toMap(),
      ],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SwapModel.fromMap(String id, Map<String, dynamic> map) {
    final requesterUid = (map['requesterUid'] as String? ?? '').trim();
    final recipientUid = (map['recipientUid'] as String? ?? '').trim();
    final rawParticipants = (map['participants'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [
          if (requesterUid.isNotEmpty) requesterUid,
          if (recipientUid.isNotEmpty) recipientUid,
        ];

    final rawHistory = (map['statusHistory'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => SwapHistoryEntry.fromMap(Map<String, dynamic>.from(e)))
            .toList() ??
        const <SwapHistoryEntry>[];

    final rawDuration = (map['sessionDuration'] as String? ?? '').trim();
    final rawExchange = (map['exchangeType'] as String? ?? '').trim();
    final rawMode = (map['sessionMode'] as String? ?? '').trim();

    return SwapModel(
      id: id,
      requesterUid: requesterUid,
      recipientUid: recipientUid,
      participants: rawParticipants,
      requesterName: (map['requesterName'] as String? ?? '').trim(),
      requesterPhotoUrl: (map['requesterPhotoUrl'] as String? ?? '').trim(),
      recipientName: (map['recipientName'] as String? ?? '').trim(),
      recipientPhotoUrl: (map['recipientPhotoUrl'] as String? ?? '').trim(),
      requesterOffersSkill:
          (map['requesterOffersSkill'] as String? ?? '').trim(),
      recipientOffersSkill:
          (map['recipientOffersSkill'] as String? ?? '').trim(),
      matchScore: (map['matchScore'] as num?)?.toDouble() ?? 0.0,
      sessionDuration: rawDuration.isNotEmpty ? rawDuration : '2 hours',
      exchangeType:
          rawExchange.isNotEmpty ? rawExchange : SwapExchangeTypes.direct,
      sessionMode: rawMode.isNotEmpty ? rawMode : SwapSessionModes.online,
      meetingNote: (map['meetingNote'] as String? ?? '').trim(),
      message: (map['message'] as String? ?? '').trim(),
      requesterAccepted: map['requesterAccepted'] == true,
      recipientAccepted: map['recipientAccepted'] == true,
      requesterCompleted: map['requesterCompleted'] == true,
      recipientCompleted: map['recipientCompleted'] == true,
      status: (map['status'] as String? ?? SwapStatus.pending).trim(),
      disputedByUid: (map['disputedByUid'] as String? ?? '').trim(),
      disputeReason: (map['disputeReason'] as String? ?? '').trim(),
      scheduledAt: _parseTimestamp(map['scheduledAt']),
      startedAt: _parseTimestamp(map['startedAt']),
      completedAt: _parseTimestamp(map['completedAt']),
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      activatedAt: _parseTimestamp(map['activatedAt']),
      statusHistory: rawHistory,
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
