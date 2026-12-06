import 'dart:async';

import 'package:get/get.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../models/smart_match_model.dart';

class MatchesController extends GetxController {
  MatchesController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final SwapRepository _swapRepository;

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final activeSection = 0.obs; // 0 = Recommended, 1 = Requests, 2 = Active Swaps
  final perfectMatchesOnly = false.obs;
  final errorMessage = ''.obs;

  final currentUser = Rxn<UserModel>();
  final allUsers = <UserModel>[].obs;
  final userSwaps = <SwapModel>[].obs;

  StreamSubscription<UserModel?>? _currentUserSubscription;
  StreamSubscription<List<UserModel>>? _usersSubscription;
  StreamSubscription<List<SwapModel>>? _swapsSubscription;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map && args['initialSection'] is int) {
      activeSection.value = (args['initialSection'] as int).clamp(0, 2);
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

    _seedCurrentUserFromDashboard();
    _subscribeToStreams();
  }

  @override
  void onClose() {
    _currentUserSubscription?.cancel();
    _usersSubscription?.cancel();
    _swapsSubscription?.cancel();
    super.onClose();
  }

  String get myUid => currentUser.value?.uid ?? '';

  List<SmartMatchResult> get recommendations {
    final me = currentUser.value;
    if (me == null) return const [];
    return SmartMatchingEngine.recommend(
      currentUser: me,
      candidates: allUsers,
      perfectMatchesOnly: perfectMatchesOnly.value,
    );
  }

  List<SwapModel> get incomingRequests {
    final uid = myUid;
    if (uid.isEmpty) return const [];
    return userSwaps.where((s) => s.isIncomingFor(uid)).toList();
  }

  List<SwapModel> get outgoingRequests {
    final uid = myUid;
    if (uid.isEmpty) return const [];
    return userSwaps.where((s) => s.isOutgoingFor(uid)).toList();
  }

  List<SwapModel> get allPendingRequests =>
      [...incomingRequests, ...outgoingRequests];

  List<SwapModel> get activeSwaps =>
      userSwaps.where((s) => s.isConfirmedActive).toList();

  int get incomingRequestCount => incomingRequests.length;

  SwapModel? openSwapWithPartner(String partnerUid) {
    for (final swap in userSwaps) {
      if ((swap.isPending || swap.isConfirmedActive) &&
          swap.participants.contains(partnerUid)) {
        return swap;
      }
    }
    return null;
  }

  void setSection(int index) {
    activeSection.value = index.clamp(0, 2);
  }

  void togglePerfectMatchesOnly(bool value) {
    perfectMatchesOnly.value = value;
  }

  void _seedCurrentUserFromDashboard() {
    if (!Get.isRegistered<DashboardController>()) return;
    final profile = Get.find<DashboardController>().userProfile.value;
    if (profile != null) {
      currentUser.value = profile;
    }
  }

  void _subscribeToStreams() {
    final authUser = _authRepository.currentUser;
    if (authUser == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    _currentUserSubscription?.cancel();
    _currentUserSubscription = _userRepository.watchUser(authUser.uid).listen(
      (user) {
        currentUser.value = user;
      },
      onError: (_) {},
    );

    _usersSubscription?.cancel();
    _usersSubscription = _userRepository.watchDiscoverableUsers().listen(
      (users) {
        allUsers.assignAll(users);
        errorMessage.value = '';
        isLoading.value = false;
      },
      onError: (Object error) {
        isLoading.value = false;
        final text = error.toString().toLowerCase();
        if (text.contains('permission-denied') ||
            text.contains('permission_denied')) {
          errorMessage.value =
              'Deploy the updated firestore.rules to load smart recommendations.';
        } else {
          errorMessage.value = 'Unable to load recommendations right now.';
        }
      },
    );

    _swapsSubscription?.cancel();
    _swapsSubscription = _swapRepository.watchUserSwaps(authUser.uid).listen(
      (swaps) {
        userSwaps.assignAll(swaps);
      },
      onError: (_) {},
    );
  }

  Future<void> refreshMatches() async {
    try {
      errorMessage.value = '';
      final users = await _userRepository.fetchDiscoverableUsers();
      allUsers.assignAll(users);
      if (_usersSubscription == null) {
        _subscribeToStreams();
      }
    } catch (_) {
      AppSnackbar.error(
        'Refresh Failed',
        'Could not refresh smart recommendations.',
      );
    }
  }

  Future<bool> sendSwapRequest({
    required SmartMatchResult match,
    required String skillYouOffer,
    required String skillYouWant,
    String sessionDuration = '2 hours',
    String exchangeType = SwapExchangeTypes.direct,
    String sessionMode = SwapSessionModes.online,
    String message = '',
  }) async {
    final me = currentUser.value;
    if (me == null) return false;

    try {
      isSubmitting.value = true;
      await _swapRepository.sendSwapRequest(
        requesterUid: me.uid,
        recipientUid: match.partner.uid,
        requesterName:
            me.fullName.isNotEmpty ? me.fullName : 'Swapistry Explorer',
        requesterPhotoUrl: me.profileImageUrl,
        recipientName: match.partner.fullName.isNotEmpty
            ? match.partner.fullName
            : 'Swapistry Partner',
        recipientPhotoUrl: match.partner.profileImageUrl,
        requesterOffersSkill: skillYouOffer,
        recipientOffersSkill: skillYouWant,
        matchScore: match.score,
        sessionDuration: sessionDuration,
        exchangeType: exchangeType,
        sessionMode: sessionMode,
        message: message,
      );
      AppSnackbar.success(
        'Swap Requested',
        'Sent to ${match.partner.fullName}. It becomes active once they accept.',
      );
      return true;
    } catch (e) {
      AppSnackbar.warning(
        'Could Not Send Request',
        e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> acceptRequest(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty) return;

    try {
      isSubmitting.value = true;
      await _swapRepository.acceptSwapRequest(
        swapId: swap.id,
        acceptingUid: uid,
      );
      AppSnackbar.success(
        'Swap Confirmed!',
        'Both users accepted. Your swap with ${swap.partnerName(uid)} is now active.',
      );
      activeSection.value = 2; // Jump to Active Swaps
    } catch (e) {
      AppSnackbar.error(
        'Accept Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> declineRequest(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty) return;

    try {
      isSubmitting.value = true;
      await _swapRepository.declineSwapRequest(
        swapId: swap.id,
        decliningUid: uid,
      );
      AppSnackbar.info(
        'Request Declined',
        'Declined swap request from ${swap.partnerName(uid)}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Action Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> cancelRequest(SwapModel swap) async {
    final uid = myUid;
    if (uid.isEmpty) return;

    try {
      isSubmitting.value = true;
      await _swapRepository.cancelSwapRequest(
        swapId: swap.id,
        cancellingUid: uid,
      );
      AppSnackbar.info(
        'Request Cancelled',
        'Cancelled swap request to ${swap.partnerName(uid)}.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Action Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }
}
