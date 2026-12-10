import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/session_model.dart';
import '../models/swap_model.dart';

class SessionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('sessions');

  CollectionReference<Map<String, dynamic>> get _swaps =>
      _firestore.collection('swaps');

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection('notifications');

  Stream<List<SessionModel>> watchUserSessions(String uid) {
    return _sessions.where('participants', arrayContains: uid).snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => SessionModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  Future<String> scheduleSession({
    required SwapModel swap,
    required String actorUid,
    required String teacherUid,
    required String learnerUid,
    required String skillName,
    required int durationMinutes,
    required DateTime startTime,
    required String mode,
    String meetingLink = '',
    String locationNote = '',
    int reminderMinutesBefore = 30,
    List<SessionModel> existingSessions = const [],
  }) async {
    if (!swap.participants.contains(actorUid)) {
      throw Exception('Only swap participants can schedule sessions.');
    }
    if (!swap.isConfirmedActive) {
      throw Exception('Accept the swap first before scheduling a session.');
    }
    if (teacherUid == learnerUid ||
        !swap.participants.contains(teacherUid) ||
        !swap.participants.contains(learnerUid)) {
      throw Exception('Teacher and learner must match the swap partners.');
    }
    if (actorUid != teacherUid) {
      throw Exception(
        'Only the teacher can schedule this session and set the online link.',
      );
    }
    if (swap.skillYouTeach(teacherUid).trim().isEmpty) {
      throw Exception(
        'Selected teacher is registered as a learner-only role in this swap.',
      );
    }
    if (!startTime.isAfter(DateTime.now())) {
      throw Exception('Please pick a future date and time.');
    }

    final cleanMode = SessionMeetingMode.all.contains(mode)
        ? mode
        : SessionMeetingMode.online;
    final cleanLink = GoogleMeetHelper.normalizeMeetingUrl(meetingLink);
    if (cleanMode == SessionMeetingMode.online &&
        cleanLink.isNotEmpty &&
        !GoogleMeetHelper.isValidMeetingUrl(cleanLink)) {
      throw Exception(
        'Enter a valid Google Meet or meeting URL starting with https://',
      );
    }

    final safeDuration =
        durationMinutes >= 15 && durationMinutes <= 240 ? durationMinutes : 60;
    final endTime = startTime.add(Duration(minutes: safeDuration));

    if (SessionAvailabilityHelper.hasConflict(
      startTime: startTime,
      endTime: endTime,
      existingSessions: existingSessions,
    )) {
      throw Exception(
        'You already have another scheduled session overlapping that time slot.',
      );
    }

    final teacherName = teacherUid == swap.requesterUid
        ? swap.requesterName
        : swap.recipientName;
    final teacherPhoto = teacherUid == swap.requesterUid
        ? swap.requesterPhotoUrl
        : swap.recipientPhotoUrl;
    final learnerName = learnerUid == swap.requesterUid
        ? swap.requesterName
        : swap.recipientName;
    final learnerPhoto = learnerUid == swap.requesterUid
        ? swap.requesterPhotoUrl
        : swap.recipientPhotoUrl;

    final safeSkill = skillName.trim().isNotEmpty
        ? skillName.trim()
        : swap.skillYouTeach(teacherUid);
    final trimmedNote = locationNote.trim();
    final safeNote =
        trimmedNote.length > 300 ? trimmedNote.substring(0, 300) : trimmedNote;
    final safeReminder = SessionReminderOptions.values.contains(
      reminderMinutesBefore,
    )
        ? reminderMinutesBefore
        : 30;

    final session = SessionModel(
      id: '',
      swapId: swap.id,
      participants: [teacherUid, learnerUid],
      teacherUid: teacherUid,
      teacherName: teacherName,
      teacherPhotoUrl: teacherPhoto,
      learnerUid: learnerUid,
      learnerName: learnerName,
      learnerPhotoUrl: learnerPhoto,
      skillName: safeSkill.length > 100 ? safeSkill.substring(0, 100) : safeSkill,
      durationMinutes: safeDuration,
      startTime: startTime,
      endTime: endTime,
      mode: cleanMode,
      meetingLink: cleanLink.length > 500 ? cleanLink.substring(0, 500) : cleanLink,
      locationNote: safeNote,
      reminderMinutesBefore: safeReminder,
      status: SessionStatus.scheduled,
      createdByUid: actorUid,
    );

    final docRef = await _sessions.add(session.toCreateMap());

    // Best-effort sync to parent swap document so Module 7 reflects the latest session.
    await _syncSwapScheduleSafe(
      swap: swap,
      actorUid: actorUid,
      startTime: startTime,
      mode: cleanMode,
      note: cleanLink.isNotEmpty ? cleanLink : safeNote,
    );

    final partnerUid = swap.partnerUid(actorUid);
    final senderName = actorUid == swap.requesterUid
        ? swap.requesterName
        : swap.recipientName;
    await _sendNotificationSafe(
      recipientUid: partnerUid,
      senderUid: actorUid,
      senderName: senderName,
      title: 'Session Scheduled: ${session.skillName}',
      body:
          '${session.formattedDate} · ${session.formattedTimeRange} ($cleanMode)',
    );

    return docRef.id;
  }

  Future<void> rescheduleSession({
    required SessionModel session,
    required String actorUid,
    required int durationMinutes,
    required DateTime startTime,
    required String mode,
    String meetingLink = '',
    String locationNote = '',
    int reminderMinutesBefore = 30,
    List<SessionModel> existingSessions = const [],
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can reschedule.');
    }
    if (actorUid != session.teacherUid) {
      throw Exception(
        'Only the teacher can reschedule this session. Message your teacher to request a change.',
      );
    }
    if (!session.isScheduled) {
      throw Exception('Only scheduled sessions can be rescheduled.');
    }
    if (!startTime.isAfter(DateTime.now())) {
      throw Exception('Please pick a future date and time.');
    }

    final cleanMode = SessionMeetingMode.all.contains(mode)
        ? mode
        : SessionMeetingMode.online;
    final cleanLink = GoogleMeetHelper.normalizeMeetingUrl(meetingLink);
    if (cleanMode == SessionMeetingMode.online &&
        cleanLink.isNotEmpty &&
        !GoogleMeetHelper.isValidMeetingUrl(cleanLink)) {
      throw Exception(
        'Enter a valid Google Meet or meeting URL starting with https://',
      );
    }

    final safeDuration =
        durationMinutes >= 15 && durationMinutes <= 240 ? durationMinutes : 60;
    final endTime = startTime.add(Duration(minutes: safeDuration));

    if (SessionAvailabilityHelper.hasConflict(
      startTime: startTime,
      endTime: endTime,
      existingSessions: existingSessions,
      ignoreSessionId: session.id,
    )) {
      throw Exception(
        'Another scheduled session overlaps that time slot.',
      );
    }

    final trimmedNote = locationNote.trim();
    final safeNote =
        trimmedNote.length > 300 ? trimmedNote.substring(0, 300) : trimmedNote;
    final safeReminder = SessionReminderOptions.values.contains(
      reminderMinutesBefore,
    )
        ? reminderMinutesBefore
        : 30;

    final sessionRef = _sessions.doc(session.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snap = await transaction.get(sessionRef);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw Exception('Session not found.');
      }
      final current = SessionModel.fromMap(snap.id, data);
      if (!current.isScheduled) {
        throw Exception('This session is no longer scheduled.');
      }

      transaction.update(sessionRef, {
        'durationMinutes': safeDuration,
        'startTime': Timestamp.fromDate(startTime),
        'endTime': Timestamp.fromDate(endTime),
        'mode': cleanMode,
        'meetingLink':
            cleanLink.length > 500 ? cleanLink.substring(0, 500) : cleanLink,
        'locationNote': safeNote,
        'reminderMinutesBefore': safeReminder,
        'status': SessionStatus.scheduled,
        'rescheduleCount': current.rescheduleCount + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    final partnerUid = session.partnerUid(actorUid);
    final senderName = actorUid == session.teacherUid
        ? session.teacherName
        : session.learnerName;
    await _sendNotificationSafe(
      recipientUid: partnerUid,
      senderUid: actorUid,
      senderName: senderName,
      title: 'Session Rescheduled: ${session.skillName}',
      body:
          '${SessionModel.formatFullDate(startTime)} · ${SessionModel.formatTime(startTime)} – ${SessionModel.formatTime(endTime)} ($cleanMode)',
    );
  }

  Future<void> startSession({
    required SessionModel session,
    required String actorUid,
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can access this session.');
    }
    if (actorUid != session.teacherUid) {
      throw Exception('Only the teacher can start this session.');
    }

    final sessionRef = _sessions.doc(session.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snap = await transaction.get(sessionRef);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw Exception('Session not found.');
      }
      final current = SessionModel.fromMap(snap.id, data);
      if (!current.isScheduled) {
        throw Exception('Only scheduled sessions can be started.');
      }
      transaction.update(sessionRef, {
        'status': SessionStatus.inProgress,
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    await _syncSwapStartedSafe(swapId: session.swapId, actorUid: actorUid);

    await _sendNotificationSafe(
      recipientUid: session.learnerUid,
      senderUid: actorUid,
      senderName: session.teacherName,
      title: 'Session Started: ${session.skillName}',
      body: session.isOnline && session.meetingLink.isNotEmpty
          ? '${session.teacherName} started the session. Join Google Meet: ${session.meetingLink}'
          : '${session.teacherName} started your ${session.skillName} session.',
    );
  }

  Future<void> updateReminder({
    required SessionModel session,
    required String actorUid,
    required int reminderMinutesBefore,
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can update reminders.');
    }
    if (!session.isOngoing) {
      throw Exception('Reminders can only be updated for ongoing sessions.');
    }
    final safeReminder = SessionReminderOptions.values.contains(
      reminderMinutesBefore,
    )
        ? reminderMinutesBefore
        : 30;
    await _sessions.doc(session.id).update({
      'reminderMinutesBefore': safeReminder,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> completeSession({
    required SessionModel session,
    required String actorUid,
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can complete a session.');
    }
    final sessionRef = _sessions.doc(session.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snap = await transaction.get(sessionRef);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw Exception('Session not found.');
      }
      final current = SessionModel.fromMap(snap.id, data);
      if (!current.isOngoing) {
        throw Exception('Only ongoing sessions can be marked completed.');
      }
      transaction.update(sessionRef, {
        'status': SessionStatus.completed,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    final partnerUid = session.partnerUid(actorUid);
    final senderName = actorUid == session.teacherUid
        ? session.teacherName
        : session.learnerName;
    await _sendNotificationSafe(
      recipientUid: partnerUid,
      senderUid: actorUid,
      senderName: senderName,
      title: 'Session Completed: ${session.skillName}',
      body: '$senderName marked your scheduled session as completed.',
    );
  }

  Future<void> cancelSession({
    required SessionModel session,
    required String actorUid,
    String reason = '',
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can cancel a session.');
    }
    final trimmedReason = reason.trim();
    final safeReason =
        trimmedReason.length > 300 ? trimmedReason.substring(0, 300) : trimmedReason;

    final sessionRef = _sessions.doc(session.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snap = await transaction.get(sessionRef);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw Exception('Session not found.');
      }
      final current = SessionModel.fromMap(snap.id, data);
      if (!current.isOngoing) {
        throw Exception('Only ongoing sessions can be cancelled.');
      }
      transaction.update(sessionRef, {
        'status': SessionStatus.cancelled,
        'cancelledByUid': actorUid,
        'cancelReason': safeReason,
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    final partnerUid = session.partnerUid(actorUid);
    final senderName = actorUid == session.teacherUid
        ? session.teacherName
        : session.learnerName;
    await _sendNotificationSafe(
      recipientUid: partnerUid,
      senderUid: actorUid,
      senderName: senderName,
      title: 'Session Cancelled: ${session.skillName}',
      body: safeReason.isNotEmpty
          ? '$senderName cancelled (${session.formattedDate}): $safeReason'
          : '$senderName cancelled the session on ${session.formattedDate}.',
    );
  }

  Future<void> sendReminderToPartner({
    required SessionModel session,
    required String actorUid,
  }) async {
    if (!session.participants.contains(actorUid)) {
      throw Exception('Only session participants can send reminders.');
    }
    final partnerUid = session.partnerUid(actorUid);
    final senderName = actorUid == session.teacherUid
        ? session.teacherName
        : session.learnerName;
    final where = session.isOnline
        ? (session.meetingLink.isNotEmpty
            ? 'Online · ${session.meetingLink}'
            : 'Online')
        : (session.locationNote.isNotEmpty
            ? 'Offline · ${session.locationNote}'
            : 'Offline');
    await _sendNotificationSafe(
      recipientUid: partnerUid,
      senderUid: actorUid,
      senderName: senderName,
      title: 'Reminder: ${session.skillName} Session',
      body: '${session.formattedDate} · ${session.formattedTimeRange} ($where)',
    );
  }

  Future<void> _syncSwapScheduleSafe({
    required SwapModel swap,
    required String actorUid,
    required DateTime startTime,
    required String mode,
    required String note,
  }) async {
    if (!(swap.isAccepted || swap.isScheduled)) return;
    try {
      final swapRef = _swaps.doc(swap.id);
      await _firestore.runTransaction<void>((transaction) async {
        final snap = await transaction.get(swapRef);
        final raw = snap.data();
        if (!snap.exists || raw == null) return;
        final latest = SwapModel.fromMap(snap.id, raw);
        if (!(latest.isAccepted || latest.isScheduled)) return;

        final history = [
          ...latest.statusHistory.map((e) => e.toMap()),
          SwapHistoryEntry(
            status: SwapStatus.scheduled,
            actorUid: actorUid,
            note: 'Scheduled $mode session (${SessionModel.formatFullDate(startTime)})',
          ).toMap(),
        ];
        final trimmedHistory = history.length > 20
            ? history.sublist(history.length - 20)
            : history;

        transaction.update(swapRef, {
          'status': SwapStatus.scheduled,
          'scheduledAt': Timestamp.fromDate(startTime),
          'sessionMode': mode,
          'meetingNote': note.length > 300 ? note.substring(0, 300) : note,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusHistory': trimmedHistory,
        });
      });
    } catch (e) {
      debugPrint('Parent swap schedule sync skipped: $e');
    }
  }

  Future<void> _syncSwapStartedSafe({
    required String swapId,
    required String actorUid,
  }) async {
    if (swapId.trim().isEmpty) return;
    try {
      final swapRef = _swaps.doc(swapId);
      await _firestore.runTransaction<void>((transaction) async {
        final snap = await transaction.get(swapRef);
        final raw = snap.data();
        if (!snap.exists || raw == null) return;
        final latest = SwapModel.fromMap(snap.id, raw);
        if (!latest.isBothAccepted ||
            (!latest.isAccepted && !latest.isScheduled)) {
          return;
        }
        final history = [
          ...latest.statusHistory.map((e) => e.toMap()),
          SwapHistoryEntry(
            status: SwapStatus.inProgress,
            actorUid: actorUid,
            note: 'Learning session started',
          ).toMap(),
        ];
        final trimmedHistory = history.length > 20
            ? history.sublist(history.length - 20)
            : history;
        transaction.update(swapRef, {
          'status': SwapStatus.inProgress,
          'startedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'statusHistory': trimmedHistory,
        });
      });
    } catch (e) {
      debugPrint('Parent swap start sync skipped: $e');
    }
  }

  Future<void> _sendNotificationSafe({
    required String recipientUid,
    required String senderUid,
    required String senderName,
    required String title,
    required String body,
  }) async {
    if (recipientUid.isEmpty ||
        senderUid.isEmpty ||
        recipientUid == senderUid) {
      return;
    }
    final safeSenderName =
        senderName.length > 100 ? senderName.substring(0, 100) : senderName;
    final safeTitle = title.length > 120 ? title.substring(0, 120) : title;
    final safeBody = body.length > 500 ? body.substring(0, 500) : body;
    try {
      await _notifications.add({
        'recipientUid': recipientUid,
        'senderUid': senderUid,
        'senderName': safeSenderName,
        'conversationId': '',
        'type': 'swap_update',
        'title': safeTitle,
        'body': safeBody,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Session notification write skipped: $e');
    }
  }
}
