import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/swap_model.dart';

class SwapRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _swaps =>
      _firestore.collection('swaps');

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection('notifications');

  Stream<List<SwapModel>> watchUserSwaps(String uid) {
    return _swaps.where('participants', arrayContains: uid).snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => SwapModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final dateA =
            a.updatedAt ??
            a.createdAt ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final dateB =
            b.updatedAt ??
            b.createdAt ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return dateB.compareTo(dateA);
      });
      return list;
    });
  }

  Future<String> sendSwapRequest({
    required String requesterUid,
    required String recipientUid,
    required String requesterName,
    required String requesterPhotoUrl,
    required String recipientName,
    required String recipientPhotoUrl,
    required String requesterOffersSkill,
    required String recipientOffersSkill,
    required double matchScore,
    String sessionDuration = '2 hours',
    String exchangeType = SwapExchangeTypes.direct,
    String sessionMode = SwapSessionModes.online,
    String meetingNote = '',
    String message = '',
  }) async {
    if (requesterUid == recipientUid) {
      throw Exception('You cannot request a skill swap with yourself.');
    }
    final cleanRequesterSkill = requesterOffersSkill.trim();
    final cleanRecipientSkill = recipientOffersSkill.trim();
    if (cleanRequesterSkill.isEmpty && cleanRecipientSkill.isEmpty) {
      throw Exception('Select at least one skill for this exchange.');
    }

    // Prevent duplicate open swaps (pending or active lifecycle) between the same pair.
    final existing = await _swaps
        .where('participants', arrayContains: requesterUid)
        .get();
    final hasOpenSwap = existing.docs.any((doc) {
      final parsed = SwapModel.fromMap(doc.id, doc.data());
      return parsed.participants.contains(recipientUid) &&
          parsed.isOpenLifecycle;
    });
    if (hasOpenSwap) {
      throw Exception(
        'You already have an open or active swap with $recipientName.',
      );
    }

    final swap = SwapModel(
      id: '',
      requesterUid: requesterUid,
      recipientUid: recipientUid,
      participants: [requesterUid, recipientUid],
      requesterName: requesterName,
      requesterPhotoUrl: requesterPhotoUrl,
      recipientName: recipientName,
      recipientPhotoUrl: recipientPhotoUrl,
      requesterOffersSkill: cleanRequesterSkill,
      recipientOffersSkill: cleanRecipientSkill,
      matchScore: matchScore.clamp(0.0, 100.0),
      sessionDuration: sessionDuration,
      exchangeType: exchangeType,
      sessionMode: sessionMode,
      meetingNote: meetingNote,
      message: message,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.pending,
    );

    final docRef = await _swaps.add(swap.toCreateMap());

    final notifySummary = (cleanRequesterSkill.isNotEmpty &&
            cleanRecipientSkill.isNotEmpty)
        ? '$requesterName offered $cleanRequesterSkill for $cleanRecipientSkill.'
        : cleanRequesterSkill.isNotEmpty
            ? '$requesterName offered to teach $cleanRequesterSkill.'
            : '$requesterName requested to learn $cleanRecipientSkill from you.';

    await _sendBestEffortNotification(
      recipientUid: recipientUid,
      senderUid: requesterUid,
      senderName: requesterName,
      title: 'New Swap Request',
      body: notifySummary,
    );

    return docRef.id;
  }

  Future<void> acceptSwapRequest({
    required String swapId,
    required String acceptingUid,
  }) async {
    await _runSwapUpdate(
      swapId: swapId,
      actorUid: acceptingUid,
      validate: (swap) {
        if (swap.recipientUid != acceptingUid) {
          throw Exception('Only the recipient can accept this swap request.');
        }
        if (!swap.isPending) {
          throw Exception('This swap request is no longer pending.');
        }
        if (!swap.requesterAccepted) {
          throw Exception('Requester acceptance is required first.');
        }
      },
      buildUpdates: (_, appendHistory) => {
        'recipientAccepted': true,
        'status': SwapStatus.accepted,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.accepted,
          'Both users agreed to the swap',
        ),
      },
      notifyTitle: (_) => 'Swap Accepted',
      notifyBody: (swap) =>
          '${swap.recipientName} accepted your swap (${swap.requesterOffersSkill} <-> ${swap.recipientOffersSkill}).',
    );
  }

  Future<void> rejectSwapRequest({
    required String swapId,
    required String rejectingUid,
  }) async {
    await _runSwapUpdate(
      swapId: swapId,
      actorUid: rejectingUid,
      validate: (swap) {
        if (swap.recipientUid != rejectingUid) {
          throw Exception('Only the recipient can reject this swap request.');
        }
        if (!swap.isPending) {
          throw Exception('This swap request is no longer pending.');
        }
      },
      buildUpdates: (_, appendHistory) => {
        'status': SwapStatus.rejected,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.rejected,
          'Request declined by recipient',
        ),
      },
      notifyTitle: (_) => 'Swap Request Declined',
      notifyBody: (swap) =>
          '${swap.recipientName} declined the swap request.',
    );
  }

  /// Legacy alias kept for existing callers in Matches and Chat.
  Future<void> declineSwapRequest({
    required String swapId,
    required String decliningUid,
  }) {
    return rejectSwapRequest(swapId: swapId, rejectingUid: decliningUid);
  }

  Future<void> cancelSwapRequest({
    required String swapId,
    required String cancellingUid,
    String reason = '',
  }) async {
    final trimmedReason = reason.trim();
    final safeReason =
        trimmedReason.length > 240 ? trimmedReason.substring(0, 240) : trimmedReason;
    await _runSwapUpdate(
      swapId: swapId,
      actorUid: cancellingUid,
      validate: (swap) {
        if (!swap.participants.contains(cancellingUid)) {
          throw Exception('Only swap participants can cancel this swap.');
        }
        if (swap.isPending) {
          if (swap.requesterUid != cancellingUid) {
            throw Exception(
              'Only the requester can cancel a pending request.',
            );
          }
          return;
        }
        if (!swap.isConfirmedActive) {
          throw Exception(
            'Only pending or ongoing swaps can be cancelled.',
          );
        }
      },
      buildUpdates: (_, appendHistory) => {
        'status': SwapStatus.cancelled,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.cancelled,
          safeReason.isNotEmpty ? 'Cancelled: $safeReason' : 'Swap cancelled',
        ),
      },
      notifyTitle: (_) => 'Swap Cancelled',
      notifyBody: (swap) => safeReason.isNotEmpty
          ? '${swap.partnerName(swap.partnerUid(cancellingUid))} cancelled the swap: $safeReason'
          : 'The skill swap was cancelled.',
    );
  }

  Future<void> scheduleSwap({
    required String swapId,
    required String actorUid,
    required DateTime scheduledAt,
    required String sessionMode,
    String meetingNote = '',
  }) async {
    final cleanMode = sessionMode.trim();
    final trimmedNote = meetingNote.trim();
    final safeNote =
        trimmedNote.length > 300 ? trimmedNote.substring(0, 300) : trimmedNote;

    await _runSwapUpdate(
      swapId: swapId,
      actorUid: actorUid,
      validate: (swap) {
        if (!swap.participants.contains(actorUid)) {
          throw Exception('Only swap participants can schedule this session.');
        }
        if (!swap.canUserTeachInSwap(actorUid)) {
          throw Exception('Only the teacher can schedule this session.');
        }
        if (!swap.isConfirmedActive || swap.isInProgress) {
          throw Exception(
            'Sessions can only be scheduled after acceptance and before starting.',
          );
        }
      },
      buildUpdates: (_, appendHistory) => {
        'status': SwapStatus.scheduled,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'sessionMode': cleanMode.isNotEmpty ? cleanMode : SwapSessionModes.online,
        'meetingNote': safeNote,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.scheduled,
          'Scheduled ${cleanMode.isNotEmpty ? cleanMode : SwapSessionModes.online} session',
        ),
      },
      notifyTitle: (_) => 'Session Scheduled',
      notifyBody: (_) =>
          'A ${cleanMode.isNotEmpty ? cleanMode : SwapSessionModes.online} swap session has been confirmed.',
    );
  }

  Future<void> startSession({
    required String swapId,
    required String actorUid,
  }) async {
    await _runSwapUpdate(
      swapId: swapId,
      actorUid: actorUid,
      validate: (swap) {
        if (!swap.participants.contains(actorUid)) {
          throw Exception('Only swap participants can start the session.');
        }
        if (!swap.canUserTeachInSwap(actorUid)) {
          throw Exception('Only the teacher can start this session.');
        }
        if (!swap.isBothAccepted ||
            (!swap.isAccepted && !swap.isScheduled)) {
          throw Exception(
            'Only accepted or scheduled swaps can be started.',
          );
        }
      },
      buildUpdates: (_, appendHistory) => {
        'status': SwapStatus.inProgress,
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.inProgress,
          'Learning session started',
        ),
      },
      notifyTitle: (_) => 'Swap Session Started',
      notifyBody: (_) => 'Your skill exchange session is now in progress.',
    );
  }

  Future<void> completeSwap({
    required String swapId,
    required String actorUid,
  }) async {
    await _runSwapUpdate(
      swapId: swapId,
      actorUid: actorUid,
      validate: (swap) {
        if (!swap.participants.contains(actorUid)) {
          throw Exception('Only swap participants can mark completion.');
        }
        if (!swap.isConfirmedActive) {
          throw Exception('Only active swaps can be marked completed.');
        }
        if (swap.hasUserMarkedCompleted(actorUid)) {
          throw Exception('You have already marked this swap as completed.');
        }
      },
      buildUpdates: (swap, appendHistory) {
        final isRequester = actorUid == swap.requesterUid;
        final nextReqCompleted =
            isRequester ? true : swap.requesterCompleted;
        final nextRecCompleted =
            isRequester ? swap.recipientCompleted : true;
        final bothCompleted = nextReqCompleted && nextRecCompleted;

        final updates = <String, dynamic>{
          if (isRequester) 'requesterCompleted': true else 'recipientCompleted': true,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusHistory': appendHistory(
            bothCompleted ? SwapStatus.completed : swap.normalizedStatus,
            bothCompleted
                ? 'Both sides marked completed'
                : 'Partner confirmed completion — awaiting other side',
          ),
        };
        if (bothCompleted) {
          updates['status'] = SwapStatus.completed;
          updates['completedAt'] = FieldValue.serverTimestamp();
        }
        return updates;
      },
      notifyTitle: (swap) {
        final isRequester = actorUid == swap.requesterUid;
        final bothCompleted = isRequester
            ? swap.recipientCompleted
            : swap.requesterCompleted;
        return bothCompleted ? 'Swap Completed!' : 'Completion Marked';
      },
      notifyBody: (swap) {
        final isRequester = actorUid == swap.requesterUid;
        final bothCompleted = isRequester
            ? swap.recipientCompleted
            : swap.requesterCompleted;
        return bothCompleted
            ? 'Both sides completed the swap (${swap.requesterOffersSkill} <-> ${swap.recipientOffersSkill}).'
            : 'Your partner marked the swap as completed. Please confirm once finished.';
      },
    );
  }

  Future<void> disputeSwap({
    required String swapId,
    required String actorUid,
    required String reason,
  }) async {
    final rawReason = reason.trim();
    if (rawReason.isEmpty) {
      throw Exception('Please explain the issue before raising a dispute.');
    }
    final trimmedReason =
        rawReason.length > 500 ? rawReason.substring(0, 500) : rawReason;

    await _runSwapUpdate(
      swapId: swapId,
      actorUid: actorUid,
      validate: (swap) {
        if (!swap.participants.contains(actorUid)) {
          throw Exception('Only swap participants can raise a dispute.');
        }
        if (!swap.isConfirmedActive) {
          throw Exception('Disputes can only be raised on active swaps.');
        }
      },
      buildUpdates: (_, appendHistory) => {
        'status': SwapStatus.disputed,
        'disputedByUid': actorUid,
        'disputeReason': trimmedReason,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': appendHistory(
          SwapStatus.disputed,
          'Issue raised: $trimmedReason',
        ),
      },
      notifyTitle: (_) => 'Swap Disputed',
      notifyBody: (_) => 'An issue was raised: $trimmedReason',
    );
  }

  Future<void> _runSwapUpdate({
    required String swapId,
    required String actorUid,
    required void Function(SwapModel swap) validate,
    required Map<String, dynamic> Function(
      SwapModel swap,
      List<Map<String, dynamic>> Function(String status, String note)
      appendHistory,
    )
    buildUpdates,
    String Function(SwapModel swap)? notifyTitle,
    String Function(SwapModel swap)? notifyBody,
  }) async {
    final swapRef = _swaps.doc(swapId);
    SwapModel? snapshotSwap;
    Map<String, dynamic>? rawSnapshotData;
    List<String> updateKeys = const [];

    try {
      await _firestore.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(swapRef);
        final rawData = snapshot.data();
        if (!snapshot.exists || rawData == null) {
          throw Exception('Swap request not found.');
        }
        rawSnapshotData = rawData;

        final swap = SwapModel.fromMap(snapshot.id, rawData);
        snapshotSwap = swap;
        validate(swap);

        List<Map<String, dynamic>> appendHistory(String status, String note) {
          final updatedHistory = [
            ...swap.statusHistory.map((e) => e.toMap()),
            SwapHistoryEntry(
              status: status,
              actorUid: actorUid,
              note: note,
            ).toMap(),
          ];
          return updatedHistory.length > 20
              ? updatedHistory.sublist(updatedHistory.length - 20)
              : updatedHistory;
        }

        final updates = buildUpdates(swap, appendHistory);
        updateKeys = updates.keys.toList();
        transaction.update(swapRef, updates);
      });
    } catch (e) {
      if (kDebugMode && rawSnapshotData != null) {
        final data = rawSnapshotData!;
        final schemaSummary = data.entries
            .map((entry) => '${entry.key}:${entry.value?.runtimeType}')
            .join(', ');
        final nullKeys = data.entries
            .where((entry) => entry.value == null)
            .map((entry) => entry.key)
            .toList();
        final participants = data['participants'];
        final orderedParticipants =
            participants is List &&
            participants.length == 2 &&
            participants[0] == data['requesterUid'] &&
            participants[1] == data['recipientUid'];
        final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final reqSkill = data['requesterOffersSkill'] as String? ?? '';
        final recSkill = data['recipientOffersSkill'] as String? ?? '';
        final reqPhoto = data['requesterPhotoUrl'] as String? ?? '';
        final recPhoto = data['recipientPhotoUrl'] as String? ?? '';
        final historyList = data['statusHistory'];
        final historyLen = historyList is List ? historyList.length : -1;
        bool isValidPhoto(String url) =>
            url.isEmpty ||
            url.startsWith('https://') ||
            url.startsWith('http://');
        debugPrint(
          'Swap update failed ($swapId) updates=$updateKeys '
          'participantsOrdered=$orderedParticipants nullKeys=$nullKeys '
          'authMatchesActor=${authUid == actorUid} '
          'status=${data['status']} '
          'reqAcc=${data['requesterAccepted']} recAcc=${data['recipientAccepted']} '
          'actorIsReq=${actorUid == data['requesterUid']} '
          'actorIsRec=${actorUid == data['recipientUid']} '
          'reqSkillLen=${reqSkill.length} recSkillLen=${recSkill.length} '
          'reqPhotoValid=${isValidPhoto(reqPhoto)} recPhotoValid=${isValidPhoto(recPhoto)} '
          'historyLen=$historyLen '
          'schema={$schemaSummary} error=$e',
        );
      }
      rethrow;
    }

    final swap = snapshotSwap;
    if (swap == null) {
      throw Exception('Swap request not found.');
    }

    final recipient = swap.partnerUid(actorUid);
    if (recipient.isNotEmpty && notifyTitle != null && notifyBody != null) {
      final senderName = actorUid == swap.requesterUid
          ? swap.requesterName
          : swap.recipientName;
      await _sendBestEffortNotification(
        recipientUid: recipient,
        senderUid: actorUid,
        senderName: senderName,
        title: notifyTitle(swap),
        body: notifyBody(swap),
      );
    }
  }

  Future<void> _sendBestEffortNotification({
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
      debugPrint('Swap notification write skipped: $e');
    }
  }
}
