import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class ChatMessageType {
  static const String text = 'text';
  static const String image = 'image';
  static const String swapRequest = 'swap_request';

  static const List<String> all = [text, image, swapRequest];
}

class ConversationParticipantInfo {
  const ConversationParticipantInfo({
    required this.fullName,
    this.profileImageUrl = '',
  });

  final String fullName;
  final String profileImageUrl;

  Map<String, dynamic> toMap() => {
        'fullName': fullName.trim(),
        'profileImageUrl': profileImageUrl.trim(),
      };

  factory ConversationParticipantInfo.fromMap(Map<String, dynamic> map) {
    return ConversationParticipantInfo(
      fullName: (map['fullName'] ?? '').toString(),
      profileImageUrl: (map['profileImageUrl'] ?? '').toString(),
    );
  }
}

class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.participants,
    this.participantProfiles = const {},
    this.unreadCounts = const {},
    this.typingUpdatedAt = const {},
    this.blockedBy = const [],
    this.lastMessageText = '',
    this.lastMessageType = ChatMessageType.text,
    this.lastMessageSenderUid = '',
    this.lastMessageAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final List<String> participants;
  final Map<String, ConversationParticipantInfo> participantProfiles;
  final Map<String, int> unreadCounts;
  final Map<String, DateTime?> typingUpdatedAt;
  final List<String> blockedBy;
  final String lastMessageText;
  final String lastMessageType;
  final String lastMessageSenderUid;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Deterministic 1-to-1 conversation document ID for any pair of users.
  static String buildConversationId(String uidA, String uidB) {
    final sorted = [uidA.trim(), uidB.trim()]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  static List<String> sortedParticipants(String uidA, String uidB) {
    final sorted = [uidA.trim(), uidB.trim()]..sort();
    return sorted;
  }

  String partnerUid(String myUid) {
    for (final uid in participants) {
      if (uid != myUid) return uid;
    }
    return '';
  }

  String partnerName(String myUid) {
    final pUid = partnerUid(myUid);
    final info = participantProfiles[pUid];
    if (info != null && info.fullName.isNotEmpty) {
      return info.fullName;
    }
    return 'Skill Partner';
  }

  String partnerPhotoUrl(String myUid) {
    final pUid = partnerUid(myUid);
    return participantProfiles[pUid]?.profileImageUrl ?? '';
  }

  int unreadCountFor(String uid) {
    final count = unreadCounts[uid] ?? 0;
    return count < 0 ? 0 : count;
  }

  bool get isBlocked => blockedBy.isNotEmpty;

  bool isBlockedByMe(String myUid) => blockedBy.contains(myUid);

  bool isBlockedByPartner(String myUid) {
    final pUid = partnerUid(myUid);
    return pUid.isNotEmpty && blockedBy.contains(pUid);
  }

  bool isPartnerTyping(String myUid, {DateTime? now}) {
    final pUid = partnerUid(myUid);
    if (pUid.isEmpty) return false;
    final typedAt = typingUpdatedAt[pUid];
    if (typedAt == null) return false;
    final reference = now ?? DateTime.now();
    return reference.difference(typedAt).abs() <= const Duration(seconds: 6);
  }

  String get lastMessagePreview {
    if (lastMessageText.trim().isNotEmpty) {
      return lastMessageText.trim();
    }
    if (lastMessageType == ChatMessageType.image) {
      return 'Sent an image';
    }
    if (lastMessageType == ChatMessageType.swapRequest) {
      return 'Sent a swap request';
    }
    return 'Say hello and discuss your skill goals';
  }

  factory ConversationModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final rawProfiles = map['participantProfiles'];
    final profiles = <String, ConversationParticipantInfo>{};
    if (rawProfiles is Map) {
      for (final entry in rawProfiles.entries) {
        if (entry.value is Map) {
          profiles[entry.key.toString()] = ConversationParticipantInfo.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final rawUnread = map['unreadCounts'];
    final unread = <String, int>{};
    if (rawUnread is Map) {
      for (final entry in rawUnread.entries) {
        final value = entry.value;
        unread[entry.key.toString()] = value is int
            ? value
            : value is num
                ? value.toInt()
                : int.tryParse(value.toString()) ?? 0;
      }
    }

    final rawTyping = map['typingUpdatedAt'];
    final typing = <String, DateTime?>{};
    if (rawTyping is Map) {
      for (final entry in rawTyping.entries) {
        final value = entry.value;
        if (value is Timestamp) {
          typing[entry.key.toString()] = value.toDate();
        } else if (value is DateTime) {
          typing[entry.key.toString()] = value;
        }
      }
    }

    return ConversationModel(
      id: documentId,
      participants: List<String>.from(map['participants'] ?? const []),
      participantProfiles: profiles,
      unreadCounts: unread,
      typingUpdatedAt: typing,
      blockedBy: List<String>.from(map['blockedBy'] ?? const []),
      lastMessageText: (map['lastMessageText'] ?? '').toString(),
      lastMessageType:
          (map['lastMessageType'] ?? ChatMessageType.text).toString(),
      lastMessageSenderUid: (map['lastMessageSenderUid'] ?? '').toString(),
      lastMessageAt: _parseTimestamp(map['lastMessageAt']),
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderUid,
    required this.recipientUid,
    this.type = ChatMessageType.text,
    this.text = '',
    this.imageUrl = '',
    this.imagePublicId = '',
    this.swapId = '',
    this.swapOfferSkill = '',
    this.swapRequestSkill = '',
    this.swapMatchScore = 0.0,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderUid;
  final String recipientUid;
  final String type;
  final String text;
  final String imageUrl;
  final String imagePublicId;
  final String swapId;
  final String swapOfferSkill;
  final String swapRequestSkill;
  final double swapMatchScore;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool isMine(String myUid) => senderUid == myUid;
  bool get isImage => type == ChatMessageType.image && imageUrl.isNotEmpty;
  bool get isSwapRequest => type == ChatMessageType.swapRequest;

  Map<String, dynamic> toCreateMap() {
    return {
      'conversationId': conversationId,
      'senderUid': senderUid,
      'recipientUid': recipientUid,
      'type': type,
      'text': text.trim(),
      'imageUrl': imageUrl.trim(),
      'imagePublicId': imagePublicId.trim(),
      'swapId': swapId.trim(),
      'swapOfferSkill': swapOfferSkill.trim(),
      'swapRequestSkill': swapRequestSkill.trim(),
      'swapMatchScore': swapMatchScore,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory ChatMessageModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final rawScore = map['swapMatchScore'];
    return ChatMessageModel(
      id: documentId,
      conversationId: (map['conversationId'] ?? '').toString(),
      senderUid: (map['senderUid'] ?? '').toString(),
      recipientUid: (map['recipientUid'] ?? '').toString(),
      type: (map['type'] ?? ChatMessageType.text).toString(),
      text: (map['text'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      imagePublicId: (map['imagePublicId'] ?? '').toString(),
      swapId: (map['swapId'] ?? '').toString(),
      swapOfferSkill: (map['swapOfferSkill'] ?? '').toString(),
      swapRequestSkill: (map['swapRequestSkill'] ?? '').toString(),
      swapMatchScore: rawScore is num ? rawScore.toDouble() : 0.0,
      isRead: map['isRead'] == true,
      readAt: _parseTimestamp(map['readAt']),
      createdAt: _parseTimestamp(map['createdAt']),
    );
  }
}

class UserPresenceModel {
  const UserPresenceModel({
    required this.uid,
    this.isOnline = false,
    this.lastSeen,
  });

  final String uid;
  final bool isOnline;
  final DateTime? lastSeen;

  bool get isRecentlyOnline {
    if (!isOnline) return false;
    if (lastSeen == null) return true;
    return DateTime.now().difference(lastSeen!).abs() <=
        const Duration(minutes: 5);
  }

  String statusText({DateTime? now}) {
    if (isOnline &&
        (lastSeen == null ||
            (now ?? DateTime.now()).difference(lastSeen!).abs() <=
                const Duration(minutes: 5))) {
      return 'Online';
    }
    if (lastSeen == null) return 'Offline';
    final diff = (now ?? DateTime.now()).difference(lastSeen!);
    if (diff.inMinutes < 1) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Last seen ${diff.inHours}h ago';
    return 'Last seen ${diff.inDays}d ago';
  }

  factory UserPresenceModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    return UserPresenceModel(
      uid: (map['uid'] ?? documentId).toString(),
      isOnline: map['isOnline'] == true,
      lastSeen: _parseTimestamp(map['lastSeen']),
    );
  }
}

DateTime? _parseTimestamp(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
