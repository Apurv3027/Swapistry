import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/core/theme/app_theme.dart';
import 'app/data/services/local_storage_service.dart';
import 'app/data/services/push_notification_service.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  const appCheckDebugToken = String.fromEnvironment(
    'SWAPISTRY_APP_CHECK_DEBUG_TOKEN',
  );
  final resolvedDebugToken = appCheckDebugToken.trim().isNotEmpty
      ? appCheckDebugToken.trim()
      : null;

  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? AndroidDebugProvider(debugToken: resolvedDebugToken)
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? AppleDebugProvider(debugToken: resolvedDebugToken)
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  } catch (e) {
    debugPrint('Firebase App Check activation skipped: $e');
  }

  final prefs = await SharedPreferences.getInstance();
  Get.put<LocalStorageService>(LocalStorageService(prefs), permanent: true);
  final pushService = Get.put<PushNotificationService>(
    PushNotificationService(),
    permanent: true,
  );
  await pushService.initializeOnStartup();

  runApp(const SwapistryApp());
}

class SwapistryApp extends StatelessWidget {
  const SwapistryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Swapistry',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.routes,
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
