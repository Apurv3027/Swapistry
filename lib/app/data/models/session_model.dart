import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

abstract final class SessionStatus {
  static const String scheduled = 'scheduled';
  static const String inProgress = 'in_progress';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';

  static const List<String> all = [
    scheduled,
    inProgress,
    completed,
    cancelled,
  ];

  static String labelFor(String status) {
    switch (status.trim().toLowerCase()) {
      case scheduled:
        return 'Scheduled';
      case inProgress:
        return 'In Progress';
      case completed:
        return 'Completed';
      case cancelled:
        return 'Cancelled';
      default:
        return 'Scheduled';
    }
  }
}

abstract final class SessionMeetingMode {
  static const String online = 'Online';
  static const String offline = 'Offline';

  static const List<String> all = [online, offline];
}

abstract final class SessionDurations {
  static const Map<int, String> labelsByMinutes = {
    30: '30 mins',
    45: '45 mins',
    60: '1 hour',
    90: '1.5 hours',
    120: '2 hours',
    180: '3 hours',
  };

  static const List<int> optionsMinutes = [30, 45, 60, 90, 120, 180];

  static int minutesFromLabel(String label) {
    final lower = label.trim().toLowerCase();
    if (lower.contains('30')) return 30;
    if (lower.contains('45')) return 45;
    if (lower.contains('1.5')) return 90;
    if (lower.contains('2')) return 120;
    if (lower.contains('3')) return 180;
    return 60;
  }

  static String labelForMinutes(int minutes) {
    return labelsByMinutes[minutes] ?? '$minutes mins';
  }
}

abstract final class SessionReminderOptions {
  static const Map<int, String> labelsByMinutes = {
    0: 'No reminder',
    15: '15 mins before',
    30: '30 mins before',
    60: '1 hour before',
    1440: '1 day before',
  };

  static const List<int> values = [0, 15, 30, 60, 1440];

  static String labelForMinutes(int minutes) {
    return labelsByMinutes[minutes] ?? '$minutes mins before';
  }
}

abstract final class GoogleMeetHelper {
  static const String newMeetUrl = 'https://meet.google.com/new';

  static bool isValidMeetingUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return false;
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'https' || scheme == 'http';
  }

  static bool isGoogleMeetUrl(String raw) {
    final trimmed = raw.trim().toLowerCase();
    return trimmed.startsWith('https://meet.google.com/') ||
        trimmed.startsWith('http://meet.google.com/');
  }

  static String normalizeMeetingUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('meet.google.com/')) {
      return 'https://$trimmed';
    }
    return trimmed;
  }
}

abstract final class SessionAvailabilityHelper {
  static bool isDateAvailable(
    DateTime date, {
    String availability = 'Flexible',
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final candidate = _dateOnly(date);
    if (candidate.isBefore(today)) return false;

    final lower = availability.trim().toLowerCase();
    if (lower.isEmpty ||
        lower.contains('flex') ||
        lower.contains('morn') ||
        lower.contains('even')) {
      return true;
    }
    if (lower == 'today') {
      return candidate == today;
    }
    if (lower == 'tomorrow') {
      return candidate == today.add(const Duration(days: 1));
    }
    if (lower.contains('weekend')) {
      return candidate.weekday == DateTime.saturday ||
          candidate.weekday == DateTime.sunday;
    }
    if (lower.contains('weekday')) {
      return candidate.weekday >= DateTime.monday &&
          candidate.weekday <= DateTime.friday;
    }
    return true;
  }

  static List<TimeOfDay> candidateSlots({String availability = 'Flexible'}) {
    final lower = availability.trim().toLowerCase();
    if (lower.contains('morn')) {
      return const [
        TimeOfDay(hour: 8, minute: 0),
        TimeOfDay(hour: 9, minute: 30),
        TimeOfDay(hour: 11, minute: 0),
        TimeOfDay(hour: 12, minute: 0),
      ];
    }
    if (lower.contains('even')) {
      return const [
        TimeOfDay(hour: 17, minute: 0),
        TimeOfDay(hour: 18, minute: 30),
        TimeOfDay(hour: 20, minute: 0),
        TimeOfDay(hour: 21, minute: 0),
      ];
    }
    return const [
      TimeOfDay(hour: 9, minute: 0),
      TimeOfDay(hour: 10, minute: 30),
      TimeOfDay(hour: 12, minute: 0),
      TimeOfDay(hour: 14, minute: 0),
      TimeOfDay(hour: 15, minute: 30),
      TimeOfDay(hour: 17, minute: 0),
      TimeOfDay(hour: 18, minute: 30),
      TimeOfDay(hour: 20, minute: 0),
    ];
  }

  static bool hasConflict({
    required DateTime startTime,
    required DateTime endTime,
    required List<SessionModel> existingSessions,
    String? ignoreSessionId,
  }) {
    for (final session in existingSessions) {
      if (ignoreSessionId != null && session.id == ignoreSessionId) continue;
      if (session.status != SessionStatus.scheduled) continue;
      final overlaps =
          startTime.isBefore(session.endTime) &&
          endTime.isAfter(session.startTime);
      if (overlaps) return true;
    }
    return false;
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}

class SessionModel {
  const SessionModel({
    required this.id,
    required this.swapId,
    required this.participants,
    required this.teacherUid,
    required this.teacherName,
    this.teacherPhotoUrl = '',
    required this.learnerUid,
    required this.learnerName,
    this.learnerPhotoUrl = '',
    required this.skillName,
    required this.durationMinutes,
    required this.startTime,
    required this.endTime,
    this.mode = SessionMeetingMode.online,
    this.meetingLink = '',
    this.locationNote = '',
    this.reminderMinutesBefore = 30,
    this.status = SessionStatus.scheduled,
    this.rescheduleCount = 0,
    this.createdByUid = '',
    this.cancelledByUid = '',
    this.cancelReason = '',
    this.createdAt,
    this.updatedAt,
    this.startedAt,
    this.cancelledAt,
    this.completedAt,
  });

  final String id;
  final String swapId;
  final List<String> participants;
  final String teacherUid;
  final String teacherName;
  final String teacherPhotoUrl;
  final String learnerUid;
  final String learnerName;
  final String learnerPhotoUrl;
  final String skillName;
  final int durationMinutes;
  final DateTime startTime;
  final DateTime endTime;
  final String mode;
  final String meetingLink;
  final String locationNote;
  final int reminderMinutesBefore;
  final String status;
  final int rescheduleCount;
  final String createdByUid;
  final String cancelledByUid;
  final String cancelReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? startedAt;
  final DateTime? cancelledAt;
  final DateTime? completedAt;

  bool get isScheduled => status == SessionStatus.scheduled;
  bool get isInProgress => status == SessionStatus.inProgress;
  bool get isOngoing => isScheduled || isInProgress;
  bool get isCompleted => status == SessionStatus.completed;
  bool get isCancelled => status == SessionStatus.cancelled;
  bool get isOnline => mode == SessionMeetingMode.online;
  bool get isRescheduled => rescheduleCount > 0 && isScheduled;

  bool isUpcoming({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return (isScheduled && endTime.isAfter(reference)) || isInProgress;
  }

  String get statusLabel => SessionStatus.labelFor(status);
  String get durationLabel => SessionDurations.labelForMinutes(durationMinutes);
  String get reminderLabel =>
      SessionReminderOptions.labelForMinutes(reminderMinutesBefore);

  String partnerUid(String myUid) =>
      myUid == teacherUid ? learnerUid : teacherUid;

  String partnerName(String myUid) =>
      myUid == teacherUid ? learnerName : teacherName;

  String partnerPhotoUrl(String myUid) =>
      myUid == teacherUid ? learnerPhotoUrl : teacherPhotoUrl;

  String roleLabelFor(String myUid) =>
      myUid == teacherUid ? 'Teaching' : 'Learning';

  String get formattedDate => formatFullDate(startTime);

  String get formattedTimeRange =>
      '${formatTime(startTime)} – ${formatTime(endTime)}';

  static String formatFullDate(DateTime dt) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String formatTime(DateTime dt) {
    final hour24 = dt.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'swapId': swapId,
      'participants': [teacherUid, learnerUid],
      'teacherUid': teacherUid,
      'teacherName': teacherName,
      'teacherPhotoUrl': teacherPhotoUrl,
      'learnerUid': learnerUid,
      'learnerName': learnerName,
      'learnerPhotoUrl': learnerPhotoUrl,
      'skillName': skillName.trim(),
      'durationMinutes': durationMinutes,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'mode': mode,
      'meetingLink': meetingLink.trim(),
      'locationNote': locationNote.trim(),
      'reminderMinutesBefore': reminderMinutesBefore,
      'status': SessionStatus.scheduled,
      'rescheduleCount': 0,
      'createdByUid': createdByUid,
      'cancelledByUid': '',
      'cancelReason': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SessionModel.fromMap(String id, Map<String, dynamic> map) {
    final teacherUid = (map['teacherUid'] as String? ?? '').trim();
    final learnerUid = (map['learnerUid'] as String? ?? '').trim();
    final rawParticipants = (map['participants'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [
          if (teacherUid.isNotEmpty) teacherUid,
          if (learnerUid.isNotEmpty) learnerUid,
        ];

    final start =
        _parseTimestamp(map['startTime']) ?? DateTime.now().add(const Duration(days: 1));
    final rawDuration = (map['durationMinutes'] as num?)?.toInt() ?? 60;
    final duration = rawDuration > 0 ? rawDuration : 60;
    final end =
        _parseTimestamp(map['endTime']) ?? start.add(Duration(minutes: duration));

    final rawMode = (map['mode'] as String? ?? SessionMeetingMode.online).trim();
    final mode = SessionMeetingMode.all.contains(rawMode)
        ? rawMode
        : SessionMeetingMode.online;

    return SessionModel(
      id: id,
      swapId: (map['swapId'] as String? ?? '').trim(),
      participants: rawParticipants,
      teacherUid: teacherUid,
      teacherName: (map['teacherName'] as String? ?? '').trim(),
      teacherPhotoUrl: (map['teacherPhotoUrl'] as String? ?? '').trim(),
      learnerUid: learnerUid,
      learnerName: (map['learnerName'] as String? ?? '').trim(),
      learnerPhotoUrl: (map['learnerPhotoUrl'] as String? ?? '').trim(),
      skillName: (map['skillName'] as String? ?? '').trim(),
      durationMinutes: duration,
      startTime: start,
      endTime: end,
      mode: mode,
      meetingLink: (map['meetingLink'] as String? ?? '').trim(),
      locationNote: (map['locationNote'] as String? ?? '').trim(),
      reminderMinutesBefore:
          (map['reminderMinutesBefore'] as num?)?.toInt() ?? 30,
      status: (map['status'] as String? ?? SessionStatus.scheduled).trim(),
      rescheduleCount: (map['rescheduleCount'] as num?)?.toInt() ?? 0,
      createdByUid: (map['createdByUid'] as String? ?? '').trim(),
      cancelledByUid: (map['cancelledByUid'] as String? ?? '').trim(),
      cancelReason: (map['cancelReason'] as String? ?? '').trim(),
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      startedAt: _parseTimestamp(map['startedAt']),
      cancelledAt: _parseTimestamp(map['cancelledAt']),
      completedAt: _parseTimestamp(map['completedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
