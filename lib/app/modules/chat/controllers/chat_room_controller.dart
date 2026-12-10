import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/cloudinary_service.dart';
import '../../../data/services/push_notification_service.dart';
import '../../matches/models/smart_match_model.dart';

class ChatRoomController extends GetxController {
  ChatRoomController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final ChatRepository _chatRepository;
  late final SwapRepository _swapRepository;
  late final CloudinaryService _cloudinaryService;
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController textController = TextEditingController();

  final isLoading = true.obs;
  final isSending = false.obs;
  final isUploadingImage = false.obs;
  final isSwapBusy = false.obs;
  final errorMessage = ''.obs;

  final currentUser = Rxn<UserModel>();
  final partnerUser = Rxn<UserModel>();
  final conversation = Rxn<ConversationModel>();
  final messages = <ChatMessageModel>[].obs;
  final partnerPresence = Rxn<UserPresenceModel>();
  final partnerSwaps = <SwapModel>[].obs;

  String conversationId = '';
  String _partnerUidArg = '';

  Timer? _typingIdleTimer;
  DateTime? _lastTypingSentAt;
  bool _isMarkedTyping = false;

  StreamSubscription<ConversationModel?>? _conversationSub;
  StreamSubscription<List<ChatMessageModel>>? _messagesSub;
  StreamSubscription<UserPresenceModel?>? _presenceSub;
  StreamSubscription<UserModel?>? _partnerSub;
  StreamSubscription<List<SwapModel>>? _swapsSub;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      if (args['conversation'] is ConversationModel) {
        final conv = args['conversation'] as ConversationModel;
        conversation.value = conv;
        conversationId = conv.id;
      }
      if (args['conversationId'] is String &&
          (args['conversationId'] as String).isNotEmpty) {
        conversationId = args['conversationId'] as String;
      }
      if (args['partner'] is UserModel) {
        final p = args['partner'] as UserModel;
        partnerUser.value = p;
        _partnerUidArg = p.uid;
      }
      if (args['partnerUid'] is String &&
          (args['partnerUid'] as String).isNotEmpty) {
        _partnerUidArg = args['partnerUid'] as String;
      }
      if (args['initialDraft'] is String &&
          (args['initialDraft'] as String).trim().isNotEmpty) {
        final draft = (args['initialDraft'] as String).trim();
        textController.text = draft;
        textController.selection = TextSelection.collapsed(
          offset: draft.length,
        );
      }
    }

    if (!autoLoad) {
      isLoading.value = false;
      return;
    }

    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _chatRepository = Get.isRegistered<ChatRepository>()
        ? Get.find<ChatRepository>()
        : Get.put<ChatRepository>(ChatRepository(), permanent: false);
    _swapRepository = Get.isRegistered<SwapRepository>()
        ? Get.find<SwapRepository>()
        : Get.put<SwapRepository>(SwapRepository(), permanent: false);
    _cloudinaryService = Get.isRegistered<CloudinaryService>()
        ? Get.find<CloudinaryService>()
        : Get.put<CloudinaryService>(CloudinaryService(), permanent: false);

    _initializeRoom();
  }

  @override
  void onClose() {
    _typingIdleTimer?.cancel();
    if (autoLoad && _isMarkedTyping && conversationId.isNotEmpty && myUid.isNotEmpty) {
      _chatRepository
          .setTyping(
            conversationId: conversationId,
            myUid: myUid,
            isTyping: false,
          )
          .catchError((_) {});
    }
    if (Get.isRegistered<PushNotificationService>()) {
      Get.find<PushNotificationService>().setOpenConversationId(null);
    }
    _conversationSub?.cancel();
    _messagesSub?.cancel();
    _presenceSub?.cancel();
    _partnerSub?.cancel();
    _swapsSub?.cancel();
    textController.dispose();
    super.onClose();
  }

  String get myUid => currentUser.value?.uid ?? '';

  String get resolvedPartnerUid {
    if (partnerUser.value != null && partnerUser.value!.uid.isNotEmpty) {
      return partnerUser.value!.uid;
    }
    if (_partnerUidArg.isNotEmpty) return _partnerUidArg;
    return conversation.value?.partnerUid(myUid) ?? '';
  }

  String get partnerDisplayName {
    final pName = partnerUser.value?.fullName ?? '';
    if (pName.isNotEmpty) return pName;
    final convName = conversation.value?.partnerName(myUid) ?? '';
    if (convName.isNotEmpty) return convName;
    return 'Skill Partner';
  }

  String get partnerPhotoUrl {
    final pPhoto = partnerUser.value?.profileImageUrl ?? '';
    if (pPhoto.isNotEmpty) return pPhoto;
    return conversation.value?.partnerPhotoUrl(myUid) ?? '';
  }

  bool get isBlocked => conversation.value?.isBlocked ?? false;

  bool get isBlockedByMe =>
      conversation.value?.isBlockedByMe(myUid) ?? false;

  bool get isBlockedByPartner =>
      conversation.value?.isBlockedByPartner(myUid) ?? false;

  bool get isPartnerTyping =>
      conversation.value?.isPartnerTyping(myUid) ?? false;

  String get headerStatusText {
    if (isBlocked) return 'Conversation blocked';
    if (isPartnerTyping) return 'Typing...';
    final presence = partnerPresence.value;
    if (presence != null) return presence.statusText();
    return 'Offline';
  }

  SwapModel? get openSwapWithPartner {
    final pUid = resolvedPartnerUid;
    if (pUid.isEmpty) return null;
    for (final swap in partnerSwaps) {
      if (swap.participants.contains(pUid) &&
          (swap.isPending || swap.isConfirmedActive)) {
        return swap;
      }
    }
    return null;
  }

  SwapModel? swapById(String swapId) {
    if (swapId.isEmpty) return null;
    for (final swap in partnerSwaps) {
      if (swap.id == swapId) return swap;
    }
    return null;
  }

  SmartMatchResult? buildMatchPreview() {
    final me = currentUser.value;
    final partner = partnerUser.value;
    if (me == null || partner == null) return null;

    return SmartMatchingEngine.evaluatePair(
      currentUser: me,
      partner: partner,
    );
  }

  Future<void> _initializeRoom() async {
    final authUid = _authRepository.currentUser?.uid;
    if (authUid == null || authUid.isEmpty) {
      errorMessage.value = 'Please sign in to access chat.';
      isLoading.value = false;
      return;
    }

    try {
      final me = await _userRepository.getUser(authUid);
      if (me == null) {
        errorMessage.value = 'Unable to load your user profile.';
        isLoading.value = false;
        return;
      }
      currentUser.value = me;

      if (partnerUser.value == null && _partnerUidArg.isNotEmpty) {
        partnerUser.value = await _userRepository.getUser(_partnerUidArg);
      }

      if (conversationId.isEmpty && resolvedPartnerUid.isNotEmpty) {
        conversationId = ConversationModel.buildConversationId(
          authUid,
          resolvedPartnerUid,
        );
      }

      if (conversation.value == null && partnerUser.value != null) {
        conversation.value = await _chatRepository.getOrCreateConversation(
          currentUser: me,
          partner: partnerUser.value!,
        );
        conversationId = conversation.value!.id;
      }

      if (conversationId.isEmpty) {
        errorMessage.value = 'Conversation details are unavailable.';
        isLoading.value = false;
        return;
      }

      if (Get.isRegistered<PushNotificationService>()) {
        Get.find<PushNotificationService>()
            .setOpenConversationId(conversationId);
      }

      _subscribeStreams(authUid);
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      isLoading.value = false;
    }
  }

  void _subscribeStreams(String authUid) {
    _conversationSub = _chatRepository.watchConversation(conversationId).listen(
      (conv) {
        if (conv != null) {
          conversation.value = conv;
          final pUid = conv.partnerUid(authUid);
          if (_partnerUidArg.isEmpty && pUid.isNotEmpty) {
            _partnerUidArg = pUid;
            _subscribePartnerStreams(pUid);
          }
        }
      },
      onError: (e) {
        errorMessage.value =
            'Unable to sync conversation. Please check your connection.';
      },
    );

    _messagesSub = _chatRepository.watchMessages(conversationId).listen(
      (list) {
        messages.assignAll(list);
        errorMessage.value = '';
        isLoading.value = false;
        _markIncomingMessagesRead(list, authUid);
      },
      onError: (e) {
        errorMessage.value =
            'Unable to load messages. Please ensure Firestore rules are deployed.';
        isLoading.value = false;
      },
    );

    _swapsSub = _swapRepository.watchUserSwaps(authUid).listen(
      (swaps) => partnerSwaps.assignAll(swaps),
      onError: (_) {},
    );

    final pUid = resolvedPartnerUid;
    if (pUid.isNotEmpty) {
      _subscribePartnerStreams(pUid);
    }
  }

  void _subscribePartnerStreams(String partnerUid) {
    _presenceSub?.cancel();
    _presenceSub = _chatRepository.watchPresence(partnerUid).listen(
      (presence) => partnerPresence.value = presence,
      onError: (_) {},
    );

    _partnerSub?.cancel();
    _partnerSub = _userRepository.watchUser(partnerUid).listen(
      (user) {
        if (user != null) partnerUser.value = user;
      },
      onError: (_) {},
    );
  }

  Future<void> _markIncomingMessagesRead(
    List<ChatMessageModel> list,
    String uid,
  ) async {
    final unread = list
        .where((msg) => !msg.isRead && msg.recipientUid == uid)
        .toList();
    final convUnread = conversation.value?.unreadCountFor(uid) ?? 0;
    if (unread.isEmpty && convUnread == 0) return;

    try {
      await _chatRepository.markConversationRead(
        conversationId: conversationId,
        myUid: uid,
        unreadIncomingMessages: unread,
      );
    } catch (_) {}
  }

  void onInputChanged(String value) {
    if (!autoLoad || conversationId.isEmpty || myUid.isEmpty || isBlocked) {
      return;
    }

    final hasText = value.trim().isNotEmpty;
    _typingIdleTimer?.cancel();

    if (!hasText) {
      _setTypingState(false);
      return;
    }

    final now = DateTime.now();
    if (!_isMarkedTyping ||
        _lastTypingSentAt == null ||
        now.difference(_lastTypingSentAt!) >= const Duration(seconds: 3)) {
      _setTypingState(true);
    }

    _typingIdleTimer = Timer(const Duration(seconds: 2), () {
      _setTypingState(false);
    });
  }

  Future<void> _setTypingState(bool typing) async {
    if (!autoLoad || conversationId.isEmpty || myUid.isEmpty) return;
    if (_isMarkedTyping == typing && !typing) return;
    _isMarkedTyping = typing;
    _lastTypingSentAt = typing ? DateTime.now() : null;
    try {
      await _chatRepository.setTyping(
        conversationId: conversationId,
        myUid: myUid,
        isTyping: typing,
      );
    } catch (_) {}
  }

  Future<void> sendTextMessage() async {
    final text = textController.text.trim();
    if (text.isEmpty || isSending.value) return;

    if (!autoLoad) {
      final me = myUid.isNotEmpty ? myUid : 'me';
      final pUid = resolvedPartnerUid.isNotEmpty ? resolvedPartnerUid : 'peer';
      messages.insert(
        0,
        ChatMessageModel(
          id: 'local-${DateTime.now().microsecondsSinceEpoch}',
          conversationId: conversationId,
          senderUid: me,
          recipientUid: pUid,
          type: ChatMessageType.text,
          text: text,
          createdAt: DateTime.now(),
        ),
      );
      textController.clear();
      return;
    }

    final me = currentUser.value;
    final pUid = resolvedPartnerUid;
    if (me == null || pUid.isEmpty) return;
    if (isBlocked) {
      AppSnackbar.warning(
        'Chat Blocked',
        'Unblock this conversation to send messages.',
      );
      return;
    }

    textController.clear();
    _typingIdleTimer?.cancel();
    _isMarkedTyping = false;
    isSending.value = true;

    try {
      await _chatRepository.sendTextMessage(
        conversationId: conversationId,
        senderUid: me.uid,
        senderName: me.fullName,
        recipientUid: pUid,
        text: text,
      );
    } catch (e) {
      textController.text = text;
      AppSnackbar.error(
        'Message Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSending.value = false;
    }
  }

  Future<void> sendPickedImage(ImageSource source) async {
    if (!autoLoad || isUploadingImage.value || isBlocked) return;
    final me = currentUser.value;
    final pUid = resolvedPartnerUid;
    if (me == null || pUid.isEmpty) return;

    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (picked == null) return;

      isUploadingImage.value = true;
      final uploadResult = await _cloudinaryService.uploadChatImage(
        filePath: picked.path,
        conversationId: conversationId,
      );

      await _chatRepository.sendImageMessage(
        conversationId: conversationId,
        senderUid: me.uid,
        senderName: me.fullName,
        recipientUid: pUid,
        imageUrl: uploadResult.secureUrl,
        imagePublicId: uploadResult.publicId,
      );
    } catch (e) {
      AppSnackbar.error(
        'Image Share Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isUploadingImage.value = false;
    }
  }

  Future<void> proposeSwap({
    required SmartMatchResult match,
    required String skillYouOffer,
    required String skillYouWant,
    String sessionDuration = '2 hours',
    String exchangeType = SwapExchangeTypes.direct,
    String sessionMode = SwapSessionModes.online,
    String message = '',
  }) async {
    if (!autoLoad || isSwapBusy.value) return;
    final me = currentUser.value;
    if (me == null) return;

    if (isBlocked) {
      AppSnackbar.warning(
        'Chat Blocked',
        'Unblock this conversation before proposing a swap.',
      );
      return;
    }

    isSwapBusy.value = true;
    try {
      final swapId = await _swapRepository.sendSwapRequest(
        requesterUid: me.uid,
        recipientUid: match.partner.uid,
        requesterName: me.fullName,
        requesterPhotoUrl: me.profileImageUrl,
        recipientName: match.partner.fullName,
        recipientPhotoUrl: match.partner.profileImageUrl,
        requesterOffersSkill: skillYouOffer,
        recipientOffersSkill: skillYouWant,
        matchScore: match.score,
        sessionDuration: sessionDuration,
        exchangeType: exchangeType,
        sessionMode: sessionMode,
        message: message,
      );

      final swap = SwapModel(
        id: swapId,
        requesterUid: me.uid,
        recipientUid: match.partner.uid,
        participants: [me.uid, match.partner.uid],
        requesterName: me.fullName,
        requesterPhotoUrl: me.profileImageUrl,
        recipientName: match.partner.fullName,
        recipientPhotoUrl: match.partner.profileImageUrl,
        requesterOffersSkill: skillYouOffer,
        recipientOffersSkill: skillYouWant,
        matchScore: match.score,
        sessionDuration: sessionDuration,
        exchangeType: exchangeType,
        sessionMode: sessionMode,
        message: message,
        requesterAccepted: true,
        recipientAccepted: false,
        status: SwapStatus.pending,
      );

      await _chatRepository.sendSwapRequestMessage(
        conversationId: conversationId,
        senderUid: me.uid,
        senderName: me.fullName,
        recipientUid: match.partner.uid,
        swap: swap,
        note: message,
      );

      AppSnackbar.success(
        'Swap Request Sent',
        'Sent swap proposal to ${match.partner.fullName}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Request Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSwapBusy.value = false;
    }
  }

  Future<void> acceptSwap(SwapModel swap) async {
    if (!autoLoad || isSwapBusy.value) return;
    isSwapBusy.value = true;
    try {
      await _swapRepository.acceptSwapRequest(
        swapId: swap.id,
        acceptingUid: myUid,
      );
      AppSnackbar.success(
        'Swap Confirmed!',
        'Both you and ${swap.partnerName(myUid)} accepted. Swap is now active.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Accept Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSwapBusy.value = false;
    }
  }

  Future<void> declineSwap(SwapModel swap) async {
    if (!autoLoad || isSwapBusy.value) return;
    isSwapBusy.value = true;
    try {
      await _swapRepository.declineSwapRequest(
        swapId: swap.id,
        decliningUid: myUid,
      );
      AppSnackbar.info(
        'Request Declined',
        'Swap request was declined.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Decline Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSwapBusy.value = false;
    }
  }

  Future<void> cancelSwap(SwapModel swap) async {
    if (!autoLoad || isSwapBusy.value) return;
    isSwapBusy.value = true;
    try {
      await _swapRepository.cancelSwapRequest(
        swapId: swap.id,
        cancellingUid: myUid,
      );
      AppSnackbar.info('Request Cancelled', 'Swap request was cancelled.');
    } catch (e) {
      AppSnackbar.error(
        'Cancel Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSwapBusy.value = false;
    }
  }

  Future<void> toggleBlockUser() async {
    if (!autoLoad) return;
    final uid = myUid;
    final pUid = resolvedPartnerUid;
    if (uid.isEmpty || pUid.isEmpty || conversationId.isEmpty) return;

    final shouldBlock = !isBlockedByMe;
    try {
      await _chatRepository.setBlocked(
        conversationId: conversationId,
        myUid: uid,
        partnerUid: pUid,
        block: shouldBlock,
      );
      if (shouldBlock) {
        AppSnackbar.warning(
          'User Blocked',
          'You blocked $partnerDisplayName. Unblock anytime from the menu.',
        );
      } else {
        AppSnackbar.success(
          'User Unblocked',
          'You can exchange messages with $partnerDisplayName again.',
        );
      }
    } catch (e) {
      AppSnackbar.error(
        'Action Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<bool> submitUserReport({
    required String reason,
    String details = '',
    bool alsoBlock = false,
  }) async {
    if (!autoLoad) return true;
    final uid = myUid;
    final pUid = resolvedPartnerUid;
    if (uid.isEmpty || pUid.isEmpty) return false;

    try {
      await _chatRepository.submitReport(
        reporterUid: uid,
        reportedUid: pUid,
        conversationId: conversationId,
        reason: reason,
        details: details,
      );
      if (alsoBlock && !isBlockedByMe && conversationId.isNotEmpty) {
        await _chatRepository.setBlocked(
          conversationId: conversationId,
          myUid: uid,
          partnerUid: pUid,
          block: true,
        );
      }
      AppSnackbar.success(
        'Report Submitted',
        'Thank you for helping keep Swapistry safe.',
      );
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Report Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }
}
