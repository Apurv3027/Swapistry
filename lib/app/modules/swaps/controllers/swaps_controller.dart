import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

class SwapsController extends GetxController {
  SwapsController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final SwapRepository _swapRepository;

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final activeTab = 0.obs; // 0 = Active, 1 = Requests, 2 = History
  final historyFilter = 'all'.obs; // all, completed, rejected, cancelled, disputed
  final searchQuery = ''.obs;
  final errorMessage = ''.obs;

  final currentUser = Rxn<UserModel>();
  final allSwaps = <SwapModel>[].obs;

  StreamSubscription<UserModel?>? _userSub;
  StreamSubscription<List<SwapModel>>? _swapsSub;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['initialTab'] is int) {
      activeTab.value = (args['initialTab'] as int).clamp(0, 2);
    }
    if (!autoLoad) {
      isLoading.value = false;
      return;
    }

    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _swapRepository = Get.isRegistered<SwapRepository>()
        ? Get.find<SwapRepository>()
        : Get.put<SwapRepository>(SwapRepository(), permanent: false);

    if (Get.isRegistered<DashboardController>()) {
      currentUser.value = Get.find<DashboardController>().userProfile.value;
    }

    _subscribeStreams();
  }

  @override
  void onClose() {
    _userSub?.cancel();
    _swapsSub?.cancel();
    super.onClose();
  }

  String get myUid {
    final profileUid = currentUser.value?.uid ?? '';
    if (profileUid.isNotEmpty) return profileUid;
    if (!autoLoad) return '';
    return _authRepository.currentUser?.uid ?? '';
  }

  List<SwapModel> get activeSwaps =>
      allSwaps.where((s) => s.isConfirmedActive).toList();

  List<SwapModel> get pendingRequests =>
      allSwaps.where((s) => s.isPending).toList();

  List<SwapModel> get incomingRequests {
    final uid = myUid;
    if (uid.isEmpty) return const [];
    return allSwaps.where((s) => s.isIncomingFor(uid)).toList();
  }

  List<SwapModel> get outgoingRequests {
    final uid = myUid;
    if (uid.isEmpty) return const [];
    return allSwaps.where((s) => s.isOutgoingFor(uid)).toList();
  }

  List<SwapModel> get historySwaps =>
      allSwaps.where((s) => s.isHistoryItem).toList();

  List<SwapModel> get filteredActiveSwaps => _applySearch(activeSwaps);

  List<SwapModel> get filteredPendingRequests => _applySearch(pendingRequests);

  List<SwapModel> get filteredHistorySwaps {
    final filter = historyFilter.value;
    final byStatus = filter == 'all'
        ? historySwaps
        : historySwaps.where((s) => s.normalizedStatus == filter).toList();
    return _applySearch(byStatus);
  }

  int get completedCount => allSwaps
      .where((s) => s.normalizedStatus == SwapStatus.completed)
      .length;

  int get activeCount => activeSwaps.length;
  int get pendingCount => pendingRequests.length;
  int get historyCount => historySwaps.length;

  void setTab(int index) {
    activeTab.value = index.clamp(0, 2);
  }

  void setHistoryFilter(String filter) {
    historyFilter.value = filter;
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  List<SwapModel> _applySearch(List<SwapModel> source) {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return source;
    final uid = myUid;
    return source.where((swap) {
      final partner = swap.partnerName(uid).toLowerCase();
      final teach = swap.skillYouTeach(uid).toLowerCase();
      final learn = swap.skillYouLearn(uid).toLowerCase();
      final status = swap.statusLabel.toLowerCase();
      return partner.contains(query) ||
          teach.contains(query) ||
          learn.contains(query) ||
          status.contains(query);
    }).toList();
  }

  void _subscribeStreams() {
    final authUid = _authRepository.currentUser?.uid;
    if (authUid == null || authUid.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    _userSub?.cancel();
    _userSub = _userRepository.watchUser(authUid).listen(
      (user) => currentUser.value = user,
      onError: (_) {},
    );

    _swapsSub?.cancel();
    _swapsSub = _swapRepository.watchUserSwaps(authUid).listen(
      (swaps) {
        allSwaps.assignAll(swaps);
        errorMessage.value = '';
        isLoading.value = false;
      },
      onError: (Object error) {
        isLoading.value = false;
        final text = error.toString().toLowerCase();
        if (text.contains('permission-denied') ||
            text.contains('permission_denied')) {
          errorMessage.value =
              'Unable to load swaps. Please deploy the updated Firestore rules.';
        } else {
          errorMessage.value = 'Unable to load swap transactions right now.';
        }
      },
    );
  }

  Future<void> refreshSwaps() async {
    if (!autoLoad) return;
    _subscribeStreams();
  }

  Future<void> acceptRequest(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.acceptSwapRequest(swapId: swap.id, acceptingUid: uid);
      AppSnackbar.success(
        'Swap Accepted',
        'Both users agreed! Schedule or start your session with ${swap.partnerName(uid)}.',
      );
      activeTab.value = 0;
    } catch (e) {
      AppSnackbar.error(
        'Accept Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> rejectRequest(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.rejectSwapRequest(swapId: swap.id, rejectingUid: uid);
      AppSnackbar.info(
        'Request Rejected',
        'Declined the swap request from ${swap.partnerName(uid)}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Reject Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> cancelSwap(SwapModel swap, {String reason = ''}) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.cancelSwapRequest(
        swapId: swap.id,
        cancellingUid: uid,
        reason: reason,
      );
      AppSnackbar.info(
        'Swap Cancelled',
        'Swap with ${swap.partnerName(uid)} was moved to History.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Cancel Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> scheduleSwap(
    SwapModel swap, {
    required DateTime scheduledAt,
    required String sessionMode,
    String meetingNote = '',
  }) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.scheduleSwap(
        swapId: swap.id,
        actorUid: uid,
        scheduledAt: scheduledAt,
        sessionMode: sessionMode,
        meetingNote: meetingNote,
      );
      AppSnackbar.success(
        'Session Scheduled',
        'Session confirmed with ${swap.partnerName(uid)}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Schedule Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> startSession(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.startSession(swapId: swap.id, actorUid: uid);
      AppSnackbar.success(
        'Session Started',
        'Swap is now In Progress with ${swap.partnerName(uid)}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Start Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> completeSwap(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      final willFinishBoth = swap.hasPartnerMarkedCompleted(uid);
      await _swapRepository.completeSwap(swapId: swap.id, actorUid: uid);
      if (willFinishBoth) {
        AppSnackbar.success(
          'Swap Completed!',
          'Both sides confirmed completion. Added to your Swap History.',
        );
      } else {
        AppSnackbar.info(
          'Completion Marked',
          'Waiting for ${swap.partnerName(uid)} to also confirm completion.',
        );
      }
    } catch (e) {
      AppSnackbar.error(
        'Complete Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> disputeSwap(SwapModel swap, {required String reason}) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _swapRepository.disputeSwap(
        swapId: swap.id,
        actorUid: uid,
        reason: reason,
      );
      AppSnackbar.warning(
        'Issue Raised',
        'This swap has been marked Disputed and recorded in History.',
      );
    } catch (e) {
      debugPrint(
        'Dispute swap (${swap.id}) by $uid failed '
        '[status=${swap.status}, reqAcc=${swap.requesterAccepted}, '
        'recAcc=${swap.recipientAccepted}, participants=${swap.participants}]: $e',
      );
      AppSnackbar.error(
        'Dispute Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }
}
