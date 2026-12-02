import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/swap_model.dart';

class SwapRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _swaps =>
      _firestore.collection('swaps');

  Stream<List<SwapModel>> watchUserSwaps(String uid) {
    return _swaps
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => SwapModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final dateA =
            a.updatedAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final dateB =
            b.updatedAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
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
    String message = '',
  }) async {
    if (requesterUid == recipientUid) {
      throw Exception('You cannot request a skill swap with yourself.');
    }

    // Prevent duplicate active or pending requests between the same pair.
    final existing = await _swaps
        .where('participants', arrayContains: requesterUid)
        .get();
    final hasOpenSwap = existing.docs.any((doc) {
      final data = doc.data();
      final participants = List<String>.from(data['participants'] ?? const []);
      final status = data['status'] as String? ?? '';
      return participants.contains(recipientUid) &&
          (status == SwapStatus.pending || status == SwapStatus.active);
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
      requesterOffersSkill: requesterOffersSkill,
      recipientOffersSkill: recipientOffersSkill,
      matchScore: matchScore,
      message: message,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.pending,
    );

    final docRef = await _swaps.add(swap.toCreateMap());
    return docRef.id;
  }

  Future<void> acceptSwapRequest({
    required String swapId,
    required String acceptingUid,
  }) async {
    final swapRef = _swaps.doc(swapId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(swapRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Swap request not found.');
      }

      final swap = SwapModel.fromMap(snapshot.id, snapshot.data()!);
      if (swap.recipientUid != acceptingUid) {
        throw Exception('Only the recipient can accept this swap request.');
      }
      if (swap.status != SwapStatus.pending) {
        throw Exception('This swap request is no longer pending.');
      }
      if (!swap.requesterAccepted) {
        throw Exception('Requester acceptance is required first.');
      }

      transaction.update(swapRef, {
        'recipientAccepted': true,
        'status': SwapStatus.active,
        'activatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> declineSwapRequest({
    required String swapId,
    required String decliningUid,
  }) async {
    final swapRef = _swaps.doc(swapId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(swapRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Swap request not found.');
      }

      final swap = SwapModel.fromMap(snapshot.id, snapshot.data()!);
      if (swap.recipientUid != decliningUid) {
        throw Exception('Only the recipient can decline this swap request.');
      }
      if (swap.status != SwapStatus.pending) {
        throw Exception('This swap request is no longer pending.');
      }

      transaction.update(swapRef, {
        'status': SwapStatus.declined,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancelSwapRequest({
    required String swapId,
    required String cancellingUid,
  }) async {
    final swapRef = _swaps.doc(swapId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(swapRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Swap request not found.');
      }

      final swap = SwapModel.fromMap(snapshot.id, snapshot.data()!);
      if (swap.requesterUid != cancellingUid) {
        throw Exception('Only the requester can cancel this swap request.');
      }
      if (swap.status != SwapStatus.pending) {
        throw Exception('This swap request is no longer pending.');
      }

      transaction.update(swapRef, {
        'status': SwapStatus.cancelled,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
