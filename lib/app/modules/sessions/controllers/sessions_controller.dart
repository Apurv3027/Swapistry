import 'dart:async';

import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_snackbar.dart';
import '../../../data/models/session_model.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../data/repositories/swap_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/services/push_notification_service.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';

class SessionsController extends GetxController {
  SessionsController({this.autoLoad = true});

  final bool autoLoad;

  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final SwapRepository _swapRepository;
  late final SessionRepository _sessionRepository;

  final isLoading = true.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  final activeViewTab = 0.obs; // 0 = Calendar, 1 = Upcoming, 2 = History
  final selectedMonth = DateTime(DateTime.now().year, DateTime.now().month).obs;
  final selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  ).obs;

  final currentUser = Rxn<UserModel>();
  final allSessions = <SessionModel>[].obs;
  final userSwaps = <SwapModel>[].obs;
  final partnerCache = <String, UserModel>{}.obs;

  StreamSubscription<UserModel?>? _userSub;
  StreamSubscription<List<SessionModel>>? _sessionsSub;
  StreamSubscription<List<SwapModel>>? _swapsSub;

  @override
  void onInit() {
    super.onInit();
    if (!autoLoad) {
      isLoading.value = false;
      return;
    }

    _authRepository = Get.find<AuthRepository>();
    _userRepository = Get.find<UserRepository>();
    _swapRepository = Get.isRegistered<SwapRepository>()
        ? Get.find<SwapRepository>()
        : Get.put<SwapRepository>(SwapRepository(), permanent: false);
    _sessionRepository = Get.isRegistered<SessionRepository>()
        ? Get.find<SessionRepository>()
        : Get.put<SessionRepository>(SessionRepository(), permanent: false);

    if (Get.isRegistered<DashboardController>()) {
      currentUser.value = Get.find<DashboardController>().userProfile.value;
    }

    _subscribeStreams();
  }

  @override
  void onClose() {
    _userSub?.cancel();
    _sessionsSub?.cancel();
    _swapsSub?.cancel();
    super.onClose();
  }

  String get myUid {
    if (autoLoad) {
      final authUid = _authRepository.currentUser?.uid ?? '';
      if (authUid.isNotEmpty) return authUid;
    }
    return currentUser.value?.uid ?? '';
  }

  List<SwapModel> get schedulableSwaps => userSwaps
      .where(
        (s) =>
            s.isBothAccepted &&
            (s.isAccepted || s.isScheduled || s.isInProgress) &&
            s.canUserTeachInSwap(myUid),
      )
      .toList();

  List<SessionModel> get upcomingSessions {
    final now = DateTime.now();
    return allSessions.where((s) => s.isUpcoming(now: now)).toList();
  }

  List<SessionModel> get historySessions {
    final now = DateTime.now();
    final list = allSessions.where((s) => !s.isUpcoming(now: now)).toList();
    list.sort((a, b) => b.startTime.compareTo(a.startTime));
    return list;
  }

  int get scheduledTodayCount {
    final now = DateTime.now();
    return allSessions.where((s) {
      return s.isScheduled &&
          s.startTime.year == now.year &&
          s.startTime.month == now.month &&
          s.startTime.day == now.day;
    }).length;
  }

  int get completedCount =>
      allSessions.where((s) => s.isCompleted).length;

  int get cancelledCount =>
      allSessions.where((s) => s.isCancelled).length;

  List<SessionModel> sessionsForDate(DateTime date) {
    return allSessions.where((s) {
      return s.startTime.year == date.year &&
          s.startTime.month == date.month &&
          s.startTime.day == date.day;
    }).toList();
  }

  void setViewTab(int tab) {
    activeViewTab.value = tab.clamp(0, 2);
  }

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    selectedDate.value = normalized;
    if (normalized.year != selectedMonth.value.year ||
        normalized.month != selectedMonth.value.month) {
      selectedMonth.value = DateTime(normalized.year, normalized.month);
    }
  }

  void changeMonth(int deltaMonths) {
    final current = selectedMonth.value;
    selectedMonth.value = DateTime(current.year, current.month + deltaMonths);
  }

  String availabilityForSwapTeacher({
    required SwapModel swap,
    required String teacherUid,
    required String skillName,
  }) {
    final teacher = teacherUid == myUid
        ? currentUser.value
        : partnerCache[teacherUid];
    if (teacher == null) return 'Flexible';
    for (final skill in teacher.teachingSkillModels) {
      if (skill.name.trim().toLowerCase() == skillName.trim().toLowerCase()) {
        return skill.availability;
      }
    }
    if (teacher.teachingSkillModels.isNotEmpty) {
      return teacher.teachingSkillModels.first.availability;
    }
    return 'Flexible';
  }

  Future<void> preloadPartnersForSwaps(List<SwapModel> swaps) async {
    if (!autoLoad) return;
    final uid = myUid;
    if (uid.isEmpty) return;
    for (final swap in swaps) {
      final pUid = swap.partnerUid(uid);
      if (pUid.isEmpty || partnerCache.containsKey(pUid)) continue;
      try {
        final user = await _userRepository.getUser(pUid);
        if (user != null) {
          partnerCache[pUid] = user;
        }
      } catch (_) {}
    }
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

    _sessionsSub?.cancel();
    _sessionsSub = _sessionRepository.watchUserSessions(authUid).listen(
      (sessions) {
        allSessions.assignAll(sessions);
        errorMessage.value = '';
        isLoading.value = false;
        _syncLocalReminders(sessions);
      },
      onError: (Object error) {
        isLoading.value = false;
        final text = error.toString().toLowerCase();
        if (text.contains('permission-denied') ||
            text.contains('permission_denied')) {
          errorMessage.value =
              'Deploy the updated firestore.rules to manage scheduled sessions.';
        } else {
          errorMessage.value = 'Unable to load scheduled sessions right now.';
        }
      },
    );

    _swapsSub?.cancel();
    _swapsSub = _swapRepository.watchUserSwaps(authUid).listen(
      (swaps) {
        userSwaps.assignAll(swaps);
        preloadPartnersForSwaps(swaps);
      },
      onError: (_) {},
    );
  }

  Future<void> _syncLocalReminders(List<SessionModel> sessions) async {
    if (!autoLoad || !Get.isRegistered<PushNotificationService>()) return;
    final push = Get.find<PushNotificationService>();
    for (final session in sessions) {
      if (session.isUpcoming() && session.reminderMinutesBefore > 0) {
        await push.scheduleSessionReminder(session);
      } else {
        await push.cancelSessionReminder(session.id);
      }
    }
  }

  Future<void> refreshSessions() async {
    if (!autoLoad) return;
    _subscribeStreams();
  }

  Future<bool> scheduleNewSession({
    required SwapModel swap,
    required String teacherUid,
    required String learnerUid,
    required String skillName,
    required int durationMinutes,
    required DateTime startTime,
    required String mode,
    String meetingLink = '',
    String locationNote = '',
    int reminderMinutesBefore = 30,
  }) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _sessionRepository.scheduleSession(
        swap: swap,
        actorUid: uid,
        teacherUid: teacherUid,
        learnerUid: learnerUid,
        skillName: skillName,
        durationMinutes: durationMinutes,
        startTime: startTime,
        mode: mode,
        meetingLink: meetingLink,
        locationNote: locationNote,
        reminderMinutesBefore: reminderMinutesBefore,
        existingSessions: allSessions.toList(),
      );
      selectDate(startTime);
      AppSnackbar.success(
        'Session Scheduled',
        '$skillName on ${SessionModel.formatFullDate(startTime)} · ${SessionModel.formatTime(startTime)}',
      );
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Schedule Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> rescheduleSession({
    required SessionModel session,
    required int durationMinutes,
    required DateTime startTime,
    required String mode,
    String meetingLink = '',
    String locationNote = '',
    int reminderMinutesBefore = 30,
  }) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _sessionRepository.rescheduleSession(
        session: session,
        actorUid: uid,
        durationMinutes: durationMinutes,
        startTime: startTime,
        mode: mode,
        meetingLink: meetingLink,
        locationNote: locationNote,
        reminderMinutesBefore: reminderMinutesBefore,
        existingSessions: allSessions.toList(),
      );
      selectDate(startTime);
      AppSnackbar.success(
        'Session Rescheduled',
        'Moved to ${SessionModel.formatFullDate(startTime)} · ${SessionModel.formatTime(startTime)}',
      );
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Reschedule Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> startSession(SessionModel session) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _sessionRepository.startSession(session: session, actorUid: uid);
      AppSnackbar.success(
        'Session Started',
        '${session.skillName} is now In Progress with ${session.learnerName}.',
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

  Future<void> requestRescheduleViaChat(
    SessionModel session, {
    String note = '',
  }) async {
    final uid = myUid;
    if (uid.isEmpty) return;

    final trimmedNote = note.trim();
    if (trimmedNote.isNotEmpty && autoLoad) {
      try {
        final chatRepo = Get.isRegistered<ChatRepository>()
            ? Get.find<ChatRepository>()
            : Get.put<ChatRepository>(ChatRepository(), permanent: false);
        final me = currentUser.value ?? await _userRepository.getUser(uid);
        final teacher = partnerCache[session.teacherUid] ??
            await _userRepository.getUser(session.teacherUid);
        if (me != null && teacher != null) {
          final conv = await chatRepo.getOrCreateConversation(
            currentUser: me,
            partner: teacher,
          );
          await chatRepo.sendTextMessage(
            conversationId: conv.id,
            senderUid: me.uid,
            senderName: me.fullName,
            recipientUid: teacher.uid,
            text: trimmedNote,
          );
        }
      } catch (_) {}
    }

    final chatList = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put<ChatListController>(ChatListController());
    await chatList.openChatByUid(
      partnerUid: session.teacherUid,
      fallbackName: session.teacherName,
      fallbackPhotoUrl: session.teacherPhotoUrl,
    );
  }

  Future<void> updateReminder(
    SessionModel session, {
    required int reminderMinutesBefore,
  }) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _sessionRepository.updateReminder(
        session: session,
        actorUid: uid,
        reminderMinutesBefore: reminderMinutesBefore,
      );
      AppSnackbar.info(
        'Reminder Updated',
        SessionReminderOptions.labelForMinutes(reminderMinutesBefore),
      );
    } catch (e) {
      AppSnackbar.error(
        'Update Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> completeSession(SessionModel session) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _sessionRepository.completeSession(session: session, actorUid: uid);
      if (Get.isRegistered<PushNotificationService>()) {
        await Get.find<PushNotificationService>().cancelSessionReminder(
          session.id,
        );
      }
      AppSnackbar.success(
        'Session Completed',
        'Marked ${session.skillName} session as completed.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Complete Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> cancelSession(
    SessionModel session, {
    String reason = '',
  }) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _sessionRepository.cancelSession(
        session: session,
        actorUid: uid,
        reason: reason,
      );
      if (Get.isRegistered<PushNotificationService>()) {
        await Get.find<PushNotificationService>().cancelSessionReminder(
          session.id,
        );
      }
      AppSnackbar.info(
        'Session Cancelled',
        'Cancelled ${session.skillName} on ${session.formattedDate}.',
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

  Future<void> sendPartnerReminder(SessionModel session) async {
    final uid = myUid;
    if (uid.isEmpty || isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      await _sessionRepository.sendReminderToPartner(
        session: session,
        actorUid: uid,
      );
      AppSnackbar.success(
        'Reminder Sent',
        'Notified ${session.partnerName(uid)} about your upcoming session.',
      );
    } catch (e) {
      AppSnackbar.error(
        'Reminder Failed',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> launchExternalUrl(String rawUrl) async {
    final normalized = GoogleMeetHelper.normalizeMeetingUrl(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null || !GoogleMeetHelper.isValidMeetingUrl(normalized)) {
      AppSnackbar.warning('Invalid Link', 'No valid meeting link is set yet.');
      return;
    }
    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        AppSnackbar.warning(
          'Could Not Open Link',
          'Copy the meeting link and open it in your browser.',
        );
      }
    } catch (_) {
      AppSnackbar.warning(
        'Could Not Open Link',
        'Copy the meeting link and open it in your browser.',
      );
    }
  }
}
