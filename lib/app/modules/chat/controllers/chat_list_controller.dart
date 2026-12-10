import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/push_notification_service.dart';
import '../../../routes/app_routes.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

class ChatListController extends GetxController {
  ChatListController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final ChatRepository _chatRepository;

  final isLoading = true.obs;
  final isOpeningChat = false.obs;
  final searchQuery = ''.obs;
  final errorMessage = ''.obs;

  final currentUser = Rxn<UserModel>();
  final conversations = <ConversationModel>[].obs;
  final blockedUids = <String>[].obs;
  final presenceByUid = <String, UserPresenceModel>{}.obs;

  StreamSubscription<UserModel?>? _currentUserSubscription;
  StreamSubscription<List<ConversationModel>>? _conversationsSubscription;
  StreamSubscription<List<String>>? _blockedSubscription;
  final Map<String, StreamSubscription<UserPresenceModel?>>
      _presenceSubscriptions = {};

  @override
  void onInit() {
    super.onInit();
    if (!autoLoad) {
      isLoading.value = false;
      return;
    }

    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _chatRepository = Get.isRegistered<ChatRepository>()
        ? Get.find<ChatRepository>()
        : Get.put<ChatRepository>(ChatRepository(), permanent: false);

    _seedCurrentUserFromDashboard();
    _subscribeToStreams();
  }

  @override
  void onClose() {
    _currentUserSubscription?.cancel();
    _conversationsSubscription?.cancel();
    _blockedSubscription?.cancel();
    for (final sub in _presenceSubscriptions.values) {
      sub.cancel();
    }
    _presenceSubscriptions.clear();
    super.onClose();
  }

  String get myUid => currentUser.value?.uid ?? '';

  int get totalUnreadCount {
    final uid = myUid;
    if (uid.isEmpty) return 0;
    var total = 0;
    for (final conversation in conversations) {
      total += conversation.unreadCountFor(uid);
    }
    return total;
  }

  List<ConversationModel> get filteredConversations {
    final q = searchQuery.value.trim().toLowerCase();
    final uid = myUid;
    if (q.isEmpty) return conversations.toList();
    return conversations.where((c) {
      final partner = c.partnerName(uid).toLowerCase();
      final preview = c.lastMessagePreview.toLowerCase();
      return partner.contains(q) || preview.contains(q);
    }).toList();
  }

  UserPresenceModel? presenceFor(String uid) => presenceByUid[uid];

  bool isUserBlocked(String uid) => blockedUids.contains(uid);

  void updateSearchQuery(String value) {
    searchQuery.value = value;
  }

  Future<void> refreshChats() async {
    final uid = _authRepository.currentUser?.uid;
    if (uid == null) return;
    isLoading.value = true;
    final me = await _userRepository.getUser(uid);
    if (me != null) currentUser.value = me;
    isLoading.value = false;
  }

  Future<void> openChatWithUser(
    UserModel partner, {
    String initialDraft = '',
  }) async {
    if (!autoLoad) return;
    if (isOpeningChat.value) return;

    final authUid = _authRepository.currentUser?.uid;
    if (authUid == null || authUid.isEmpty) {
      AppSnackbar.warning('Sign In Required', 'Please sign in to chat.');
      return;
    }

    if (partner.uid == authUid) {
      AppSnackbar.info('Note', 'You cannot start a chat with yourself.');
      return;
    }

    isOpeningChat.value = true;
    try {
      final me =
          currentUser.value ?? await _userRepository.getUser(authUid);
      if (me == null) {
        AppSnackbar.error('Error', 'Unable to load your profile.');
        return;
      }
      currentUser.value = me;

      final conversation = await _chatRepository.getOrCreateConversation(
        currentUser: me,
        partner: partner,
      );

      await Get.toNamed(
        AppRoutes.chatRoom,
        arguments: {
          'conversationId': conversation.id,
          'conversation': conversation,
          'partner': partner,
          'partnerUid': partner.uid,
          if (initialDraft.trim().isNotEmpty)
            'initialDraft': initialDraft.trim(),
        },
      );
    } catch (e, stack) {
      debugPrint('openChatWithUser failed: $e\n$stack');
      final raw = e.toString().replaceFirst('Exception: ', '');
      final friendly = raw.contains('permission-denied')
          ? 'Firestore denied chat access. Deploy updated firestore.rules (`firebase deploy --only firestore:rules --project swapistry-122dd`).'
          : raw;
      AppSnackbar.error('Chat Unavailable', friendly);
    } finally {
      isOpeningChat.value = false;
    }
  }

  Future<void> openChatByUid({
    required String partnerUid,
    String fallbackName = 'Skill Partner',
    String fallbackPhotoUrl = '',
    String initialDraft = '',
  }) async {
    if (!autoLoad) return;
    final loadedPartner = await _userRepository.getUser(partnerUid);
    if (loadedPartner != null) {
      await openChatWithUser(loadedPartner, initialDraft: initialDraft);
      return;
    }

    await openChatWithUser(
      UserModel(
        uid: partnerUid,
        fullName: fallbackName,
        email: '',
        profileImageUrl: fallbackPhotoUrl,
        authProvider: 'email',
      ),
      initialDraft: initialDraft,
    );
  }

  void openConversation(ConversationModel conversation) {
    final pUid = conversation.partnerUid(myUid);
    Get.toNamed(
      AppRoutes.chatRoom,
      arguments: {
        'conversationId': conversation.id,
        'conversation': conversation,
        'partnerUid': pUid,
      },
    );
  }

  void _seedCurrentUserFromDashboard() {
    if (Get.isRegistered<DashboardController>()) {
      final dashboard = Get.find<DashboardController>();
      if (dashboard.userProfile.value != null) {
        currentUser.value = dashboard.userProfile.value;
      }
    }
  }

  void _subscribeToStreams() {
    final uid = _authRepository.currentUser?.uid;
    if (uid == null) {
      isLoading.value = false;
      return;
    }

    if (Get.isRegistered<PushNotificationService>()) {
      Get.find<PushNotificationService>().bindUser(uid);
    }

    _currentUserSubscription = _userRepository.watchUser(uid).listen(
      (user) {
        if (user != null) currentUser.value = user;
      },
      onError: (_) {},
    );

    _blockedSubscription = _chatRepository.watchBlockedUsers(uid).listen(
      (blocked) => blockedUids.assignAll(blocked),
      onError: (_) {},
    );

    _conversationsSubscription = _chatRepository.watchConversations(uid).listen(
      (list) {
        conversations.assignAll(list);
        errorMessage.value = '';
        isLoading.value = false;
        _syncPresenceListeners(uid, list);
      },
      onError: (e) {
        errorMessage.value =
            'Unable to load conversations. Make sure Firestore rules are deployed.';
        isLoading.value = false;
      },
    );
  }

  void _syncPresenceListeners(
    String myUid,
    List<ConversationModel> items,
  ) {
    final activePartnerUids = items
        .map((c) => c.partnerUid(myUid))
        .where((id) => id.isNotEmpty)
        .toSet();

    final removed = _presenceSubscriptions.keys
        .where((id) => !activePartnerUids.contains(id))
        .toList();
    for (final uid in removed) {
      _presenceSubscriptions.remove(uid)?.cancel();
    }

    for (final partnerUid in activePartnerUids) {
      if (_presenceSubscriptions.containsKey(partnerUid)) continue;
      _presenceSubscriptions[partnerUid] =
          _chatRepository.watchPresence(partnerUid).listen(
        (presence) {
          if (presence != null) {
            presenceByUid[partnerUid] = presence;
          }
        },
        onError: (_) {},
      );
    }
  }
}
