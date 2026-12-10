import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../routes/app_routes.dart';
import '../models/session_model.dart';
import '../repositories/chat_repository.dart';

const AndroidNotificationChannel _swapistryNotificationChannel =
    AndroidNotificationChannel(
  'swapistry_messages_channel',
  'Messages & Swap Requests',
  description: 'Real-time Swapistry chat messages and skill swap updates.',
  importance: Importance.max,
  playSound: true,
  enableVibration: true,
);

const AndroidNotificationChannel _sessionReminderChannel =
    AndroidNotificationChannel(
  'swapistry_session_reminders_channel',
  'Session Reminders',
  description: 'Upcoming scheduled skill exchange session reminders.',
  importance: Importance.high,
  playSound: true,
  enableVibration: true,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    // If FCM sent a data-only message while the app is in background or killed,
    // display a native OS notification banner immediately.
    if (message.notification == null) {
      final title = message.data['title']?.toString() ?? 'Swapistry';
      final body = message.data['body']?.toString() ?? '';
      if (body.isEmpty) return;

      final plugin = FlutterLocalNotificationsPlugin();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings();
      await plugin.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
      );

      final androidPlugin = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin
          ?.createNotificationChannel(_swapistryNotificationChannel);

      final payload = jsonEncode({
        'conversationId': message.data['conversationId']?.toString() ?? '',
        'senderUid': message.data['senderUid']?.toString() ?? '',
      });

      await plugin.show(
        (message.messageId ?? title + body).hashCode & 0x7fffffff,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _swapistryNotificationChannel.id,
            _swapistryNotificationChannel.name,
            channelDescription: _swapistryNotificationChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        payload: payload,
      );
    }
  } catch (e) {
    debugPrint('FCM background notification skipped: $e');
  }
}

class PushNotificationService extends GetxService with WidgetsBindingObserver {
  PushNotificationService({ChatRepository? chatRepository})
      : _chatRepository = chatRepository ?? ChatRepository();

  final ChatRepository _chatRepository;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMessageSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<List<Map<String, dynamic>>>? _inAppNotificationsSub;

  String? _activeUid;
  String? _bindingUid;
  String? _openConversationId;
  bool _fcmInitialized = false;
  bool _localPluginInitialized = false;
  bool _timezonesInitialized = false;
  Future<void>? _bindingFuture;
  Map<String, String>? _pendingNavigationArgs;
  final Set<String> _shownNotificationIds = <String>{};

  void setOpenConversationId(String? conversationId) {
    _openConversationId = conversationId;
  }

  Future<void> initializeOnStartup() async {
    await _ensureLocalNotificationsInitialized();
  }

  Future<void> bindUser(String uid) async {
    final normalized = uid.trim();
    if (normalized.isEmpty) return;

    if (_bindingFuture != null && _bindingUid == normalized) {
      await _bindingFuture;
      return;
    }

    if (_activeUid == normalized) {
      await _setPresenceSafe(normalized, isOnline: true);
      _consumePendingNavigation();
      return;
    }

    _bindingUid = normalized;
    final future = _performBindUser(normalized);
    _bindingFuture = future;
    try {
      await future;
    } finally {
      if (identical(_bindingFuture, future)) {
        _bindingFuture = null;
        _bindingUid = null;
      }
    }
  }

  Future<void> _performBindUser(String normalized) async {
    await unbindUser();
    _activeUid = normalized;

    WidgetsBinding.instance.addObserver(this);
    await _ensureLocalNotificationsInitialized();
    await _setPresenceSafe(normalized, isOnline: true);
    await _initFirebaseMessaging(normalized);
    _listenToInAppNotifications(normalized);
    _consumePendingNavigation();
  }

  Future<void> unbindUser() async {
    final previousUid = _activeUid;
    _activeUid = null;
    _openConversationId = null;

    await _inAppNotificationsSub?.cancel();
    _inAppNotificationsSub = null;
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    _shownNotificationIds.clear();

    WidgetsBinding.instance.removeObserver(this);
    if (previousUid != null && previousUid.isNotEmpty) {
      await _setPresenceSafe(previousUid, isOnline: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) return;
    final online = state == AppLifecycleState.resumed;
    _setPresenceSafe(uid, isOnline: online);
  }

  Future<void> _setPresenceSafe(String uid, {required bool isOnline}) async {
    try {
      await _chatRepository.setPresence(uid: uid, isOnline: isOnline);
    } catch (e) {
      debugPrint('Presence update skipped: $e');
    }
  }

  Future<void> _ensureLocalNotificationsInitialized() async {
    if (_localPluginInitialized) return;
    _localPluginInitialized = true;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestSoundPermission: true,
        requestBadgePermission: true,
        defaultPresentAlert: true,
        defaultPresentBanner: true,
        defaultPresentSound: true,
        defaultPresentBadge: true,
      );

      await _localNotifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: (response) {
          _handleLocalNotificationPayload(response.payload);
        },
      );

      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin
          ?.createNotificationChannel(_swapistryNotificationChannel);
      await androidPlugin
          ?.createNotificationChannel(_sessionReminderChannel);
      await androidPlugin?.requestNotificationsPermission();

      final launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        final parsed = _parsePayload(payload);
        if (parsed != null) {
          _pendingNavigationArgs = parsed;
        }
      }
    } catch (e) {
      debugPrint('Local notifications setup skipped: $e');
    }
  }

  Future<void> showDeviceNotification({
    required String idSeed,
    required String title,
    required String body,
    String conversationId = '',
    String senderUid = '',
  }) async {
    if (body.trim().isEmpty) return;
    await _ensureLocalNotificationsInitialized();

    final payload = jsonEncode({
      'conversationId': conversationId,
      'senderUid': senderUid,
    });

    try {
      await _localNotifications.show(
        idSeed.hashCode & 0x7fffffff,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _swapistryNotificationChannel.id,
            _swapistryNotificationChannel.name,
            channelDescription: _swapistryNotificationChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            ticker: title,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Failed to show device notification: $e');
    }
  }

  Future<void> scheduleSessionReminder(SessionModel session) async {
    await cancelSessionReminder(session.id);

    if (!session.isScheduled || session.reminderMinutesBefore <= 0) {
      return;
    }

    final triggerTime = session.startTime.subtract(
      Duration(minutes: session.reminderMinutesBefore),
    );
    if (!triggerTime.isAfter(DateTime.now())) {
      return;
    }

    await _ensureLocalNotificationsInitialized();
    _ensureTimezonesInitialized();

    try {
      final tzTrigger = tz.TZDateTime.from(triggerTime, tz.local);
      final locationText = session.isOnline
          ? (session.meetingLink.isNotEmpty
              ? 'Google Meet ready'
              : 'Online session')
          : (session.locationNote.isNotEmpty
              ? session.locationNote
              : 'In-person session');

      final payload = jsonEncode({
        'route': 'sessions',
        'sessionId': session.id,
      });

      await _localNotifications.zonedSchedule(
        _sessionReminderNotificationId(session.id),
        'Upcoming Session: ${session.skillName}',
        'Starts ${session.formattedTimeRange} · $locationText',
        tzTrigger,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _sessionReminderChannel.id,
            _sessionReminderChannel.name,
            channelDescription: _sessionReminderChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Session reminder scheduling skipped: $e');
    }
  }

  Future<void> cancelSessionReminder(String sessionId) async {
    if (sessionId.trim().isEmpty) return;
    try {
      await _localNotifications.cancel(
        _sessionReminderNotificationId(sessionId),
      );
    } catch (e) {
      debugPrint('Session reminder cancellation skipped: $e');
    }
  }

  int _sessionReminderNotificationId(String sessionId) {
    return ('session_reminder_$sessionId').hashCode & 0x7fffffff;
  }

  void _ensureTimezonesInitialized() {
    if (_timezonesInitialized) return;
    _timezonesInitialized = true;
    try {
      tz_data.initializeTimeZones();
    } catch (e) {
      debugPrint('Timezone init skipped: $e');
    }
  }

  Future<void> _initFirebaseMessaging(String uid) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Standard FCM registration token used by Firebase Admin SDK HTTP v1.
      try {
        // ignore: deprecated_member_use
        final fcmToken = await messaging.getToken();
        if (fcmToken != null && fcmToken.isNotEmpty) {
          await _chatRepository.saveFcmToken(
            uid: uid,
            token: fcmToken,
            platform: defaultTargetPlatform.name,
          );
        }
      } catch (e) {
        debugPrint('FCM getToken skipped: $e');
      }

      _tokenRefreshSub?.cancel();
      // ignore: deprecated_member_use
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        final active = _activeUid;
        if (active != null && active.isNotEmpty && newToken.isNotEmpty) {
          _chatRepository
              .saveFcmToken(
                uid: active,
                token: newToken,
                platform: defaultTargetPlatform.name,
              )
              .catchError((_) {});
        }
      });

      if (!_fcmInitialized) {
        _fcmInitialized = true;

        _foregroundMessageSub = FirebaseMessaging.onMessage.listen((message) {
          final conversationId =
              message.data['conversationId']?.toString() ?? '';
          final senderUid = message.data['senderUid']?.toString() ?? '';
          if (conversationId.isNotEmpty &&
              conversationId == _openConversationId) {
            return;
          }

          final title = message.notification?.title ??
              message.data['title']?.toString() ??
              'Swapistry';
          final body = message.notification?.body ??
              message.data['body']?.toString() ??
              '';
          if (body.isNotEmpty) {
            showDeviceNotification(
              idSeed: message.messageId ?? '$conversationId-$body',
              title: title,
              body: body,
              conversationId: conversationId,
              senderUid: senderUid,
            );
          }
        });

        _openedAppSub =
            FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);

        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          final conversationId =
              initialMessage.data['conversationId']?.toString() ?? '';
          final senderUid =
              initialMessage.data['senderUid']?.toString() ?? '';
          if (conversationId.isNotEmpty) {
            _pendingNavigationArgs = {
              'conversationId': conversationId,
              if (senderUid.isNotEmpty) 'partnerUid': senderUid,
            };
          }
        }
      }
    } catch (e) {
      debugPrint('FCM initialization skipped: $e');
    }
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final conversationId = message.data['conversationId']?.toString() ?? '';
    final partnerUid = message.data['senderUid']?.toString() ?? '';
    _navigateToChat(
      conversationId: conversationId,
      partnerUid: partnerUid,
    );
  }

  void _handleLocalNotificationPayload(String? payload) {
    final parsed = _parsePayload(payload);
    if (parsed == null) return;
    if (parsed['route'] == 'sessions') {
      Get.toNamed(AppRoutes.sessions);
      return;
    }
    _navigateToChat(
      conversationId: parsed['conversationId'] ?? '',
      partnerUid: parsed['partnerUid'] ?? '',
    );
  }

  Map<String, String>? _parsePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        final route = (decoded['route'] ?? '').toString().trim();
        if (route == 'sessions') {
          return {'route': 'sessions'};
        }
        final conversationId =
            (decoded['conversationId'] ?? '').toString().trim();
        final senderUid = (decoded['senderUid'] ?? '').toString().trim();
        if (conversationId.isNotEmpty) {
          return {
            'conversationId': conversationId,
            if (senderUid.isNotEmpty) 'partnerUid': senderUid,
          };
        }
      }
    } catch (_) {}
    return null;
  }

  void _consumePendingNavigation() {
    final pending = _pendingNavigationArgs;
    if (pending == null) return;
    _pendingNavigationArgs = null;

    final conversationId = pending['conversationId'] ?? '';
    final partnerUid = pending['partnerUid'] ?? '';
    if (conversationId.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigateToChat(
        conversationId: conversationId,
        partnerUid: partnerUid,
      );
    });
  }

  void _navigateToChat({
    required String conversationId,
    String partnerUid = '',
  }) {
    if (conversationId.isEmpty || conversationId == _openConversationId) return;
    Get.toNamed(
      AppRoutes.chatRoom,
      arguments: {
        'conversationId': conversationId,
        if (partnerUid.isNotEmpty) 'partnerUid': partnerUid,
      },
    );
  }

  void _listenToInAppNotifications(String uid) {
    _inAppNotificationsSub?.cancel();
    var isInitialSnapshot = true;

    _inAppNotificationsSub =
        _chatRepository.watchUnreadNotifications(uid).listen(
      (items) {
        if (isInitialSnapshot) {
          isInitialSnapshot = false;
          for (final item in items) {
            final id = (item['id'] ?? '').toString();
            if (id.isNotEmpty) _shownNotificationIds.add(id);
          }
          return;
        }

        for (final item in items) {
          final id = (item['id'] ?? '').toString();
          if (id.isEmpty || _shownNotificationIds.contains(id)) continue;
          _shownNotificationIds.add(id);

          final conversationId = (item['conversationId'] ?? '').toString();
          final senderUid = (item['senderUid'] ?? '').toString();
          if (conversationId.isNotEmpty &&
              conversationId == _openConversationId) {
            _chatRepository.markNotificationRead(id).catchError((_) {});
            continue;
          }

          final title = (item['title'] ?? 'Swapistry').toString();
          final body = (item['body'] ?? '').toString();
          if (body.isNotEmpty) {
            showDeviceNotification(
              idSeed: id,
              title: title,
              body: body,
              conversationId: conversationId,
              senderUid: senderUid,
            );
            _chatRepository.markNotificationRead(id).catchError((_) {});
          }
        }
      },
      onError: (_) {},
    );
  }

  @override
  void onClose() {
    _inAppNotificationsSub?.cancel();
    _tokenRefreshSub?.cancel();
    _foregroundMessageSub?.cancel();
    _openedAppSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
