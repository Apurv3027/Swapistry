import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_model.dart';
import '../models/swap_model.dart';
import '../models/user_model.dart';

class ChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection('conversations');

  CollectionReference<Map<String, dynamic>> get _presence =>
      _firestore.collection('user_presence');

  CollectionReference<Map<String, dynamic>> get _userBlocks =>
      _firestore.collection('user_blocks');

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('reports');

  CollectionReference<Map<String, dynamic>> get _userDevices =>
      _firestore.collection('user_devices');

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection('notifications');

  CollectionReference<Map<String, dynamic>> _messagesRef(
    String conversationId,
  ) =>
      _conversations.doc(conversationId).collection('messages');

  Future<ConversationModel> getOrCreateConversation({
    required UserModel currentUser,
    required UserModel partner,
  }) async {
    final myUid = currentUser.uid.trim();
    final partnerUid = partner.uid.trim();
    if (myUid.isEmpty || partnerUid.isEmpty || myUid == partnerUid) {
      throw Exception('Cannot start a conversation with this user.');
    }

    final conversationId =
        ConversationModel.buildConversationId(myUid, partnerUid);
    final docRef = _conversations.doc(conversationId);

    final participants =
        ConversationModel.sortedParticipants(myUid, partnerUid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        transaction.set(docRef, {
          'participants': participants,
          'participantProfiles': {
            myUid: ConversationParticipantInfo(
              fullName: currentUser.fullName,
              profileImageUrl: currentUser.profileImageUrl,
            ).toMap(),
            partnerUid: ConversationParticipantInfo(
              fullName: partner.fullName,
              profileImageUrl: partner.profileImageUrl,
            ).toMap(),
          },
          'unreadCounts': {
            myUid: 0,
            partnerUid: 0,
          },
          'typingUpdatedAt': <String, dynamic>{},
          'blockedBy': <String>[],
          'lastMessageText': '',
          'lastMessageType': ChatMessageType.text,
          'lastMessageSenderUid': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(docRef, {
          'participantProfiles.$myUid': ConversationParticipantInfo(
            fullName: currentUser.fullName,
            profileImageUrl: currentUser.profileImageUrl,
          ).toMap(),
          'participantProfiles.$partnerUid': ConversationParticipantInfo(
            fullName: partner.fullName,
            profileImageUrl: partner.profileImageUrl,
          ).toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    final created = await docRef.get();
    return ConversationModel.fromMap(
      created.data() ?? <String, dynamic>{'participants': participants},
      documentId: conversationId,
    );
  }

  Stream<List<ConversationModel>> watchConversations(String uid) {
    return _conversations
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map(
            (doc) => ConversationModel.fromMap(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();
      items.sort((a, b) {
        final aTime =
            a.lastMessageAt ?? a.updatedAt ?? a.createdAt ?? DateTime(1970);
        final bTime =
            b.lastMessageAt ?? b.updatedAt ?? b.createdAt ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Stream<ConversationModel?> watchConversation(String conversationId) {
    return _conversations.doc(conversationId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return ConversationModel.fromMap(data, documentId: snapshot.id);
    });
  }

  Stream<List<ChatMessageModel>> watchMessages(
    String conversationId, {
    int limit = 100,
  }) {
    return _messagesRef(conversationId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => ChatMessageModel.fromMap(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();
    });
  }

  Future<void> sendTextMessage({
    required String conversationId,
    required String senderUid,
    required String senderName,
    required String recipientUid,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await _writeMessage(
      conversationId: conversationId,
      senderUid: senderUid,
      senderName: senderName,
      recipientUid: recipientUid,
      type: ChatMessageType.text,
      text: trimmed,
      previewText: trimmed,
      notificationTitle: senderName.isNotEmpty ? senderName : 'New message',
      notificationBody: trimmed,
    );
  }

  Future<void> sendImageMessage({
    required String conversationId,
    required String senderUid,
    required String senderName,
    required String recipientUid,
    required String imageUrl,
    required String imagePublicId,
    String caption = '',
  }) async {
    final trimmedCaption = caption.trim();
    final preview =
        trimmedCaption.isNotEmpty ? trimmedCaption : 'Sent an image';

    await _writeMessage(
      conversationId: conversationId,
      senderUid: senderUid,
      senderName: senderName,
      recipientUid: recipientUid,
      type: ChatMessageType.image,
      text: trimmedCaption,
      imageUrl: imageUrl,
      imagePublicId: imagePublicId,
      previewText: preview,
      notificationTitle:
          senderName.isNotEmpty ? '$senderName sent an image' : 'New image',
      notificationBody: preview,
    );
  }

  Future<void> sendSwapRequestMessage({
    required String conversationId,
    required String senderUid,
    required String senderName,
    required String recipientUid,
    required SwapModel swap,
    String note = '',
  }) async {
    final summary = (swap.requesterOffersSkill.isNotEmpty &&
            swap.recipientOffersSkill.isNotEmpty)
        ? 'Swap Proposal: ${swap.requesterOffersSkill} <-> ${swap.recipientOffersSkill}'
        : swap.requesterOffersSkill.isNotEmpty
            ? 'Mentorship Offer: Teaching ${swap.requesterOffersSkill}'
            : 'Learning Request: ${swap.recipientOffersSkill}';
    await _writeMessage(
      conversationId: conversationId,
      senderUid: senderUid,
      senderName: senderName,
      recipientUid: recipientUid,
      type: ChatMessageType.swapRequest,
      text: note.trim(),
      swapId: swap.id,
      swapOfferSkill: swap.requesterOffersSkill,
      swapRequestSkill: swap.recipientOffersSkill,
      swapMatchScore: swap.matchScore,
      previewText: summary,
      notificationTitle:
          senderName.isNotEmpty ? '$senderName proposed a swap' : 'Swap request',
      notificationBody: summary,
    );
  }

  Future<void> _writeMessage({
    required String conversationId,
    required String senderUid,
    required String senderName,
    required String recipientUid,
    required String type,
    required String previewText,
    required String notificationTitle,
    required String notificationBody,
    String text = '',
    String imageUrl = '',
    String imagePublicId = '',
    String swapId = '',
    String swapOfferSkill = '',
    String swapRequestSkill = '',
    double swapMatchScore = 0.0,
  }) async {
    final convRef = _conversations.doc(conversationId);
    final msgRef = _messagesRef(conversationId).doc();
    final notifRef = _notifications.doc();

    final message = ChatMessageModel(
      id: msgRef.id,
      conversationId: conversationId,
      senderUid: senderUid,
      recipientUid: recipientUid,
      type: type,
      text: text,
      imageUrl: imageUrl,
      imagePublicId: imagePublicId,
      swapId: swapId,
      swapOfferSkill: swapOfferSkill,
      swapRequestSkill: swapRequestSkill,
      swapMatchScore: swapMatchScore,
    );

    await _firestore.runTransaction((transaction) async {
      final convSnap = await transaction.get(convRef);
      if (!convSnap.exists || convSnap.data() == null) {
        throw Exception('Conversation not found.');
      }

      final convData = convSnap.data()!;
      final blocked = List<String>.from(convData['blockedBy'] ?? const []);
      if (blocked.isNotEmpty) {
        throw Exception('Messaging is unavailable because this chat is blocked.');
      }

      transaction.set(msgRef, message.toCreateMap());
      transaction.update(convRef, {
        'lastMessageText': previewText,
        'lastMessageType': type,
        'lastMessageSenderUid': senderUid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'typingUpdatedAt.$senderUid': FieldValue.delete(),
        'unreadCounts.$recipientUid': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notifRef, {
        'recipientUid': recipientUid,
        'senderUid': senderUid,
        'senderName': senderName,
        'conversationId': conversationId,
        'type': type == ChatMessageType.swapRequest
            ? 'swap_request'
            : 'chat_message',
        'title': notificationTitle,
        'body': notificationBody,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markConversationRead({
    required String conversationId,
    required String myUid,
    required List<ChatMessageModel> unreadIncomingMessages,
  }) async {
    final convRef = _conversations.doc(conversationId);
    final batch = _firestore.batch();

    batch.update(convRef, {
      'unreadCounts.$myUid': 0,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final msg in unreadIncomingMessages.take(40)) {
      if (!msg.isRead && msg.recipientUid == myUid) {
        batch.update(_messagesRef(conversationId).doc(msg.id), {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
  }

  Future<void> setTyping({
    required String conversationId,
    required String myUid,
    required bool isTyping,
  }) async {
    await _conversations.doc(conversationId).update({
      'typingUpdatedAt.$myUid':
          isTyping ? FieldValue.serverTimestamp() : FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setBlocked({
    required String conversationId,
    required String myUid,
    required String partnerUid,
    required bool block,
  }) async {
    final batch = _firestore.batch();
    batch.update(_conversations.doc(conversationId), {
      'blockedBy': block
          ? FieldValue.arrayUnion([myUid])
          : FieldValue.arrayRemove([myUid]),
      'typingUpdatedAt.$myUid': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _userBlocks.doc(myUid),
      {
        'uid': myUid,
        'blockedUids': block
            ? FieldValue.arrayUnion([partnerUid])
            : FieldValue.arrayRemove([partnerUid]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Stream<List<String>> watchBlockedUsers(String myUid) {
    return _userBlocks.doc(myUid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return const <String>[];
      return List<String>.from(data['blockedUids'] ?? const []);
    });
  }

  Future<void> submitReport({
    required String reporterUid,
    required String reportedUid,
    required String conversationId,
    required String reason,
    String details = '',
  }) async {
    await _reports.add({
      'reporterUid': reporterUid,
      'reportedUid': reportedUid,
      'conversationId': conversationId,
      'reason': reason.trim(),
      'details': details.trim(),
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setPresence({
    required String uid,
    required bool isOnline,
  }) async {
    if (uid.trim().isEmpty) return;
    await _presence.doc(uid).set(
      {
        'uid': uid,
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<UserPresenceModel?> watchPresence(String uid) {
    return _presence.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserPresenceModel.fromMap(data, documentId: snapshot.id);
    });
  }

  Future<void> saveFcmToken({
    required String uid,
    required String token,
    required String platform,
  }) async {
    if (uid.trim().isEmpty || token.trim().isEmpty) return;
    await _userDevices.doc(uid).set(
      {
        'uid': uid,
        'fcmToken': token.trim(),
        'platform': platform,
        'notificationsEnabled': true,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<List<Map<String, dynamic>>> watchUnreadNotifications(String uid) {
    return _notifications
        .where('recipientUid', isEqualTo: uid)
        .limit(25)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .where((item) => item['isRead'] != true)
          .toList();
      items.sort((a, b) {
        final aTs = _parseTimestamp(a['createdAt']) ?? DateTime(1970);
        final bTs = _parseTimestamp(b['createdAt']) ?? DateTime(1970);
        return bTs.compareTo(aTs);
      });
      return items;
    });
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _notifications.doc(notificationId).update({'isRead': true});
  }
}

DateTime? _parseTimestamp(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
