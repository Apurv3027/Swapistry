import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class SwapStatus {
  static const String pending = 'pending';
  static const String active = 'active';
  static const String declined = 'declined';
  static const String cancelled = 'cancelled';
  static const String completed = 'completed';

  static const List<String> all = [
    pending,
    active,
    declined,
    cancelled,
    completed,
  ];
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
    this.message = '',
    this.requesterAccepted = true,
    this.recipientAccepted = false,
    this.status = SwapStatus.pending,
    this.createdAt,
    this.updatedAt,
    this.activatedAt,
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
  final String message;
  final bool requesterAccepted;
  final bool recipientAccepted;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? activatedAt;

  /// A swap is only active once BOTH users have accepted it.
  bool get isBothAccepted => requesterAccepted && recipientAccepted;
  bool get isConfirmedActive => status == SwapStatus.active && isBothAccepted;
  bool get isPending => status == SwapStatus.pending;

  bool isIncomingFor(String uid) => isPending && recipientUid == uid;
  bool isOutgoingFor(String uid) => isPending && requesterUid == uid;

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

  Map<String, dynamic> toCreateMap() {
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
      'message': message.trim(),
      'requesterAccepted': true,
      'recipientAccepted': false,
      'status': SwapStatus.pending,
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
      message: (map['message'] as String? ?? '').trim(),
      requesterAccepted: map['requesterAccepted'] == true,
      recipientAccepted: map['recipientAccepted'] == true,
      status: (map['status'] as String? ?? SwapStatus.pending).trim(),
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      activatedAt: _parseTimestamp(map['activatedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
