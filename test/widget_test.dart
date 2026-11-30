import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:swapistry/app/data/models/user_model.dart';
import 'package:swapistry/app/data/services/local_storage_service.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_primary_button.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_scaffold.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_text_field.dart';
import 'package:swapistry/app/modules/auth/widgets/google_sign_in_button.dart';
import 'package:swapistry/app/modules/intro/controllers/intro_controller.dart';
import 'package:swapistry/app/modules/intro/views/intro_view.dart';
import 'package:swapistry/app/routes/app_pages.dart';
import 'package:swapistry/app/routes/app_routes.dart';
import 'package:swapistry/app/widgets/confirm_logout_dialog.dart';
import 'package:swapistry/app/widgets/gradient_shell.dart';
import 'package:swapistry/app/widgets/responsive_layout.dart';
import 'package:swapistry/app/widgets/role_selector_cards.dart';
import 'package:swapistry/app/widgets/skill_pill_chip.dart';

void main() {
  testWidgets('AuthTextField renders label, hint, and validates input', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: AuthTextField(
              controller: controller,
              label: 'Email Address',
              hint: 'Enter your email',
              prefixIcon: Icons.email_outlined,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Email is required';
                }
                return null;
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.byIcon(Icons.email_outlined), findsOneWidget);

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Email is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'user@example.com');
    expect(formKey.currentState!.validate(), isTrue);
  });

  test('LocalStorageService stores onboarding completion per user', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    expect(storage.isOnboardingCompleted('uid_1'), isFalse);
    expect(storage.hasSeenIntro, isFalse);

    await storage.setOnboardingCompleted('uid_1', true);
    await storage.setLastLoginEmail('user@example.com');
    await storage.setHasSeenIntro(true);

    expect(storage.isOnboardingCompleted('uid_1'), isTrue);
    expect(storage.isOnboardingCompleted('uid_2'), isFalse);
    expect(storage.lastLoginEmail, 'user@example.com');
    expect(storage.hasSeenIntro, isTrue);
  });

  test('UserModel preserves Cloudinary fields and defaults', () {
    final user = UserModel(
      uid: 'u123',
      fullName: 'Test User',
      email: 'test@example.com',
      authProvider: 'email',
      profileImageUrl: 'https://res.cloudinary.com/demo/image/upload/v1/a.jpg',
      profileImagePublicId: 'swapistry/profiles/u123/a',
    );

    final restored = UserModel.fromMap(user.toMap());

    expect(restored.uid, 'u123');
    expect(restored.credits, 100);
    expect(
      restored.profileImageUrl,
      'https://res.cloudinary.com/demo/image/upload/v1/a.jpg',
    );
    expect(restored.profileImagePublicId, 'swapistry/profiles/u123/a');
  });

  test('AppPages registers splash, auth, onboarding, and dashboard routes', () {
    final registeredNames = AppPages.routes.map((page) => page.name).toSet();

    expect(
      registeredNames,
      containsAll([
        AppRoutes.splash,
        AppRoutes.intro,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
        AppRoutes.emailVerification,
        AppRoutes.onboarding,
        AppRoutes.dashboard,
      ]),
    );

    for (final page in AppPages.routes) {
      expect(page.transition, isNotNull);
      expect(page.transitionDuration, isNotNull);
    }
  });

  testWidgets('confirmAndLogout prompts before calling onConfirm', (
    WidgetTester tester,
  ) async {
    var loggedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => confirmAndLogout(context, () async {
                loggedOut = true;
              }),
              child: const Text('Open Logout'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Logout'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(loggedOut, isFalse);

    await tester.tap(find.text('Open Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(loggedOut, isTrue);
  });

  testWidgets('GoogleSignInButton renders SVG icon and triggers callback', (
    WidgetTester tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoogleSignInButton(
            label: 'Continue with Google',
            onPressed: () {
              tapped = true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    expect(tapped, isTrue);
  });

  testWidgets('AuthScaffold and AuthPrimaryButton render without overflow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScaffold(
          headerSubtitle: 'Welcome',
          headerTitle: 'Log in',
          cardSubtitle: 'Enter your existing account details',
          child: AuthPrimaryButton(label: 'Log in', onPressed: () {}),
        ),
      ),
    );

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Log in'), findsNWidgets(2));
    expect(find.text('Enter your existing account details'), findsOneWidget);
  });

  testWidgets('IntroView renders first-install walkthrough slides', (
    WidgetTester tester,
  ) async {
    Get.put(IntroController());
    addTearDown(() => Get.delete<IntroController>());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: IntroView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Welcome,\nExplorer!'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('SkillPillChip and GradientActionButton render inside GradientShell', (
    WidgetTester tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GradientShell(
            child: Column(
              children: [
                SkillPillChip(
                  label: 'Flutter',
                  selected: true,
                  onTap: () {
                    tapped = true;
                  },
                ),
                GradientActionButton(
                  label: 'Next',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Flutter'));
    expect(tapped, isTrue);
  });

  testWidgets('SkillPillChip and ResponsiveCenter adapt to narrow and tablet widths', (
    WidgetTester tester,
  ) async {
    expect(ResponsiveBreakpoints.horizontalPadding(320), 16);
    expect(ResponsiveBreakpoints.horizontalPadding(400), 24);
    expect(ResponsiveBreakpoints.horizontalPadding(800), 32);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            viewInsets: EdgeInsets.only(bottom: 260),
          ),
          child: Scaffold(
            body: GradientShell(
              child: SingleChildScrollView(
                child: ResponsiveCenter(
                  maxWidth: 560,
                  child: Column(
                    children: [
                      SkillPillChip(
                        label: 'Very Long Custom Skill Exchange Topic Name',
                        subtitle: 'Intermediate',
                        selected: true,
                        onDelete: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      find.text('Very Long Custom Skill Exchange Topic Name · Intermediate'),
      findsOneWidget,
    );
  });

  test('UserModel defaults to Teacher + Learner roles and supports switching', () {
    final user = UserModel(
      uid: 'u_role',
      fullName: 'Role Tester',
      email: 'role@example.com',
      authProvider: 'email',
    );

    expect(user.roles, UserRoles.defaultRoles);
    expect(user.activeRole, UserRoles.both);
    expect(user.isTeacher, isTrue);
    expect(user.isLearner, isTrue);
    expect(user.roleLabel, 'Teacher + Learner');

    final teacherOnly = user.copyWith(
      roles: const [UserRoles.teacher],
      activeRole: UserRoles.both,
    );
    expect(teacherOnly.activeRole, UserRoles.teacher);
    expect(teacherOnly.roleLabel, 'Teacher');

    final restored = UserModel.fromMap(user.toMap());
    expect(restored.roles, UserRoles.defaultRoles);
    expect(restored.activeRole, UserRoles.both);
  });

  testWidgets('RoleSelectionTile renders and toggles role selection', (
    WidgetTester tester,
  ) async {
    var selected = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => RoleSelectionTile(
              role: RoleMetadata.teacher,
              selected: selected,
              onTap: () {
                setState(() => selected = !selected);
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Teacher'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();
    expect(selected, isFalse);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
  });
}
