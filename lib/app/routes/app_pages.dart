import 'package:flutter/animation.dart';
import 'package:get/get.dart';

import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/views/email_verification_view.dart';
import '../modules/auth/views/forgot_password_view.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/register_view.dart';
import '../modules/chat/bindings/chat_binding.dart';
import '../modules/chat/views/chat_list_view.dart';
import '../modules/chat/views/chat_room_view.dart';
import '../modules/dashboard/bindings/dashboard_binding.dart';
import '../modules/dashboard/views/dashboard_view.dart';
import '../modules/explore/bindings/explore_binding.dart';
import '../modules/explore/views/explore_view.dart';
import '../modules/intro/bindings/intro_binding.dart';
import '../modules/matches/bindings/matches_binding.dart';
import '../modules/matches/views/matches_view.dart';
import '../modules/intro/views/intro_view.dart';
import '../modules/onboarding/bindings/onboarding_binding.dart';
import '../modules/onboarding/views/onboarding_view.dart';
import '../modules/sessions/bindings/sessions_binding.dart';
import '../modules/sessions/views/sessions_view.dart';
import '../modules/skills/bindings/skills_binding.dart';
import '../modules/skills/views/skills_management_view.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/swaps/bindings/swaps_binding.dart';
import '../modules/swaps/views/swaps_view.dart';
import 'app_routes.dart';

class AppPages {
  static const Duration _defaultDuration = Duration(milliseconds: 300);

  static GetPage<dynamic> _buildPage({
    required String name,
    required GetPageBuilder page,
    Bindings? binding,
    Transition transition = Transition.cupertino,
    Duration duration = _defaultDuration,
    Curve curve = Curves.easeInOutCubic,
  }) {
    return GetPage<dynamic>(
      name: name,
      page: page,
      binding: binding,
      transition: transition,
      transitionDuration: duration,
      curve: curve,
    );
  }

  static final routes = [
    _buildPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
      transition: Transition.fade,
      duration: const Duration(milliseconds: 250),
    ),
    _buildPage(
      name: AppRoutes.intro,
      page: () => const IntroView(),
      binding: IntroBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.login,
      page: () => LoginView(),
      binding: AuthBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.register,
      page: () => RegisterView(),
      binding: AuthBinding(),
      transition: Transition.cupertino,
    ),
    _buildPage(
      name: AppRoutes.forgotPassword,
      page: () => ForgotPasswordView(),
      binding: AuthBinding(),
      transition: Transition.cupertino,
    ),
    _buildPage(
      name: AppRoutes.emailVerification,
      page: () => const EmailVerificationView(),
      binding: AuthBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 320),
    ),
    _buildPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.explore,
      page: () => const ExploreView(),
      binding: ExploreBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.matches,
      page: () => const MatchesView(),
      binding: MatchesBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.swaps,
      page: () => const SwapsView(),
      binding: SwapsBinding(),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 300),
    ),
    _buildPage(
      name: AppRoutes.sessions,
      page: () => const SessionsView(),
      binding: SessionsBinding(),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 300),
    ),
    _buildPage(
      name: AppRoutes.chats,
      page: () => const ChatListView(),
      binding: ChatListBinding(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    ),
    _buildPage(
      name: AppRoutes.chatRoom,
      page: () => const ChatRoomView(),
      binding: ChatRoomBinding(),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 300),
    ),
    _buildPage(
      name: AppRoutes.skillsManagement,
      page: () => const SkillsManagementView(),
      binding: SkillsBinding(),
      transition: Transition.cupertino,
      duration: const Duration(milliseconds: 300),
    ),
  ];
}
