import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:swapistry/app/core/constants/skill_catalog.dart';
import 'package:swapistry/app/core/theme/app_colors.dart';
import 'package:swapistry/app/core/theme/app_theme.dart';
import 'package:swapistry/app/data/models/skill_model.dart';
import 'package:swapistry/app/data/models/user_model.dart';
import 'package:swapistry/app/data/services/local_storage_service.dart';
import 'package:swapistry/app/data/services/location_service.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_primary_button.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_scaffold.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_social_section.dart';
import 'package:swapistry/app/modules/auth/widgets/auth_text_field.dart';
import 'package:swapistry/app/modules/auth/widgets/google_sign_in_button.dart';
import 'package:swapistry/app/data/models/chat_model.dart';
import 'package:swapistry/app/data/models/session_model.dart';
import 'package:swapistry/app/data/models/swap_model.dart';
import 'package:swapistry/app/modules/chat/controllers/chat_list_controller.dart';
import 'package:swapistry/app/modules/chat/controllers/chat_room_controller.dart';
import 'package:swapistry/app/modules/chat/views/chat_list_view.dart';
import 'package:swapistry/app/modules/chat/views/chat_room_view.dart';
import 'package:swapistry/app/modules/dashboard/widgets/profile_statistics_section.dart';
import 'package:swapistry/app/modules/explore/controllers/explore_controller.dart';
import 'package:swapistry/app/modules/explore/models/explore_models.dart';
import 'package:swapistry/app/modules/explore/views/explore_view.dart';
import 'package:swapistry/app/modules/intro/controllers/intro_controller.dart';
import 'package:swapistry/app/modules/matches/controllers/matches_controller.dart';
import 'package:swapistry/app/modules/matches/models/smart_match_model.dart';
import 'package:swapistry/app/modules/matches/views/matches_view.dart';
import 'package:swapistry/app/modules/matches/widgets/swap_request_dialog.dart';
import 'package:swapistry/app/modules/intro/views/intro_view.dart';
import 'package:swapistry/app/modules/sessions/controllers/sessions_controller.dart';
import 'package:swapistry/app/modules/sessions/views/sessions_view.dart';
import 'package:swapistry/app/modules/sessions/widgets/schedule_session_sheet.dart';
import 'package:swapistry/app/modules/skills/controllers/skills_controller.dart';
import 'package:swapistry/app/modules/skills/views/skills_management_view.dart';
import 'package:swapistry/app/modules/skills/widgets/skill_detail_card.dart';
import 'package:swapistry/app/modules/skills/widgets/skill_form_sheet.dart';
import 'package:swapistry/app/modules/splash/views/splash_view.dart';
import 'package:swapistry/app/modules/swaps/controllers/swaps_controller.dart';
import 'package:swapistry/app/modules/swaps/views/swaps_view.dart';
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

  testWidgets('IntroView renders first-install walkthrough slides and paginates', (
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
    expect(find.text('Everyone Has Something to Teach'), findsOneWidget);
    expect(
      find.text('Your knowledge has value. Share it with the world.'),
      findsOneWidget,
    );
    expect(find.text('Next'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Find Your Perfect Learning Match'), findsOneWidget);
    expect(
      find.text('The right connection can unlock new possibilities.'),
      findsOneWidget,
    );
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Learn More. Grow Together.'), findsOneWidget);
    expect(
      find.text('Every skill you share brings you one step forward.'),
      findsOneWidget,
    );
    expect(find.text('Get Started'), findsOneWidget);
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

  test('AppColors and AppTheme apply Warm Plum & Champagne palette', () {
    expect(AppColors.royalPlum, const Color(0xFF321B3B));
    expect(AppColors.softIvory, const Color(0xFFFAF7F2));
    expect(AppColors.pureWhite, const Color(0xFFFFFFFF));
    expect(AppColors.mutedPlum, const Color(0xFF49304F));
    expect(AppColors.paleLavender, const Color(0xFFDCD3E5));
    expect(AppColors.champagneGold, const Color(0xFFD8B978));
    expect(AppColors.terracotta, const Color(0xFFC98262));
    expect(AppColors.sageGreen, const Color(0xFF82958A));
    expect(AppColors.darkPlum, const Color(0xFF291D2D));
    expect(AppColors.mutedGrey, const Color(0xFF817982));
    expect(AppColors.warmBeige, const Color(0xFFE9DFD5));

    final theme = AppTheme.light;
    expect(theme.scaffoldBackgroundColor, AppColors.softIvory);
    expect(theme.colorScheme.primary, AppColors.royalPlum);
    expect(theme.colorScheme.secondary, AppColors.mutedPlum);
    expect(theme.colorScheme.surface, AppColors.pureWhite);
    expect(theme.colorScheme.onSurface, AppColors.darkPlum);
    expect(theme.colorScheme.outline, AppColors.warmBeige);
    expect(theme.chipTheme.selectedColor, AppColors.paleLavender);
  });

  testWidgets('SplashView renders Swapistry branding and progress indicator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashView(),
      ),
    );
    await tester.pump();

    expect(find.text('Swapistry'), findsOneWidget);
    expect(find.text('Exchange Skills. Expand Horizons.'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/app_logo.png',
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  test('UserModel.buildLocationMap and getters normalize location data', () {
    final locationMap = UserModel.buildLocationMap(
      city: '  Ahmedabad ',
      country: ' India ',
      countryCode: 'in',
      latitude: 23.0225,
      longitude: 72.5714,
    );

    expect(locationMap['city'], 'Ahmedabad');
    expect(locationMap['country'], 'India');
    expect(locationMap['cityNormalized'], 'ahmedabad');
    expect(locationMap['countryNormalized'], 'india');
    expect(locationMap['countryCode'], 'IN');
    expect(locationMap['latitude'], 23.0225);
    expect(locationMap['longitude'], 72.5714);

    final user = UserModel(
      uid: 'u_loc',
      fullName: 'Location Tester',
      email: 'loc@example.com',
      authProvider: 'email',
      location: locationMap,
    );

    expect(user.city, 'Ahmedabad');
    expect(user.country, 'India');
    expect(user.countryCode, 'IN');
    expect(user.locationDisplay, 'Ahmedabad, India');
  });

  test('LocationService.parseNominatimAddress handles city and town fallbacks', () {
    final cityAddress = LocationService.parseNominatimAddress({
      'city': 'Ahmedabad',
      'state': 'Gujarat',
      'country': 'India',
      'country_code': 'in',
    });
    expect(cityAddress.city, 'Ahmedabad');
    expect(cityAddress.state, 'Gujarat');
    expect(cityAddress.country, 'India');
    expect(cityAddress.countryCode, 'IN');

    final townAddress = LocationService.parseNominatimAddress({
      'town': 'Palo Alto',
      'state': 'California',
      'country': 'United States',
      'country_code': 'us',
    });
    expect(townAddress.city, 'Palo Alto');
    expect(townAddress.countryCode, 'US');

    const suggestion = LocationSuggestion(
      city: 'Singapore',
      state: 'Singapore',
      country: 'Singapore',
      countryCode: 'SG',
    );
    expect(suggestion.displayLabel, 'Singapore, Singapore');
  });

  test('ProfileStatistics parses, clamps, and formats dynamic values', () {
    final defaults = ProfileStatistics.fromMap(null);
    expect(defaults.totalSessionsCompleted, 0);
    expect(defaults.formattedHoursTaught, '0h');
    expect(defaults.formattedHoursLearned, '0h');
    expect(defaults.creditsEarned, 0);
    expect(defaults.creditsSpent, 0);
    expect(defaults.formattedRating, '0.0');

    final user = UserModel.fromMap({
      'uid': 'u_stats',
      'fullName': 'Stats User',
      'email': 'stats@example.com',
      'authProvider': 'email',
      'statistics': {
        'totalSessionsCompleted': 14,
        'totalHoursTaught': 18.5,
        'totalHoursLearned': 9,
        'creditsEarned': 240,
        'creditsSpent': 110,
        'averageRating': 4.85,
        'ratingCount': 12,
      },
    });

    expect(user.statistics.totalSessionsCompleted, 14);
    expect(user.statistics.formattedHoursTaught, '18.5h');
    expect(user.statistics.formattedHoursLearned, '9h');
    expect(user.statistics.creditsEarned, 240);
    expect(user.statistics.creditsSpent, 110);
    expect(user.statistics.formattedRating, '4.8');
    expect(user.statistics.ratingCount, 12);

    final serialized = UserModel.fromMap(user.toMap());
    expect(serialized.statistics.totalSessionsCompleted, 14);
    expect(serialized.statistics.creditsEarned, 240);
  });

  testWidgets('ProfileStatisticsSection displays all 6 statistics dynamically', (
    WidgetTester tester,
  ) async {
    const stats = ProfileStatistics(
      totalSessionsCompleted: 12,
      totalHoursTaught: 16.5,
      totalHoursLearned: 8.0,
      creditsEarned: 180,
      creditsSpent: 75,
      averageRating: 4.9,
      ratingCount: 9,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: ProfileStatisticsSection(statistics: stats),
          ),
        ),
      ),
    );

    expect(find.text('Profile Statistics'), findsOneWidget);
    expect(find.text('Sessions Completed'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Hours Taught'), findsOneWidget);
    expect(find.text('16.5h'), findsOneWidget);
    expect(find.text('Hours Learned'), findsOneWidget);
    expect(find.text('8h'), findsOneWidget);
    expect(find.text('Credits Earned'), findsOneWidget);
    expect(find.text('180'), findsOneWidget);
    expect(find.text('Credits Spent'), findsOneWidget);
    expect(find.text('75'), findsOneWidget);
    expect(find.text('Average Rating'), findsOneWidget);
    expect(find.text('4.9'), findsOneWidget);
    expect(find.text('(9)'), findsOneWidget);
  });

  test('SkillCatalog and SkillModel support rich skill fields and legacy maps', () {
    final categoryNames = SkillCatalog.categories.map((c) => c.name).toList();
    expect(
      categoryNames,
      containsAll([
        'Photography',
        'Music',
        'Programming',
        'Design',
        'Cooking',
        'Fitness',
      ]),
    );

    final matches = SkillCatalog.search('flutter', category: 'Programming');
    expect(matches, isNotEmpty);
    expect(matches.first.name, 'Flutter Development');

    final legacySkill = SkillModel.fromMap({
      'name': 'Guitar',
      'level': 'Advanced',
    });
    expect(legacySkill.category, 'Music');
    expect(legacySkill.experience, 'Advanced');
    expect(legacySkill.teachingMode, 'Both');
    expect(legacySkill.availability, 'Weekends');
    expect(legacySkill.sessionDuration, '1 hour');

    const richSkill = SkillModel(
      id: 'flutter_dev_1',
      name: 'Flutter Development',
      category: 'Programming',
      experience: 'Intermediate',
      teachingExperience: '1 year',
      description: 'Flutter app development',
      teachingMode: 'Both',
      availability: 'Weekends',
      sessionDuration: '1 hour',
      isSuggested: true,
    );
    final restored = SkillModel.fromMap(richSkill.toMap());
    expect(restored.id, 'flutter_dev_1');
    expect(restored.name, 'Flutter Development');
    expect(restored.category, 'Programming');
    expect(restored.experience, 'Intermediate');
    expect(restored.teachingExperience, '1 year');
    expect(restored.description, 'Flutter app development');
    expect(restored.teachingMode, 'Both');
    expect(restored.availability, 'Weekends');
    expect(restored.sessionDuration, '1 hour');
    expect(restored.isSuggested, isTrue);

    expect(
      AppPages.routes.map((p) => p.name),
      contains(AppRoutes.skillsManagement),
    );
  });

  testWidgets('SkillDetailCard displays all 8 skill fields', (
    WidgetTester tester,
  ) async {
    const skill = SkillModel(
      id: 's1',
      name: 'Flutter Development',
      category: 'Programming',
      experience: 'Intermediate',
      teachingExperience: '1 year',
      description: 'Flutter app development',
      teachingMode: 'Both',
      availability: 'Weekends',
      sessionDuration: '1 hour',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: SkillDetailCard(
              skill: skill,
              isTeaching: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Flutter Development'), findsOneWidget);
    expect(find.text('Programming'), findsOneWidget);
    expect(find.text('Flutter app development'), findsOneWidget);
    expect(find.text('Experience: Intermediate'), findsOneWidget);
    expect(find.text('Teaching: 1 year'), findsOneWidget);
    expect(find.text('Mode: Both'), findsOneWidget);
    expect(find.text('Availability: Weekends'), findsOneWidget);
    expect(find.text('Duration: 1 hour'), findsOneWidget);
  });

  testWidgets('SkillFormSheet supports catalog selection and submitting a full skill', (
    WidgetTester tester,
  ) async {
    SkillModel? submittedSkill;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  submittedSkill = await showSkillFormSheet(
                    context,
                    isTeaching: true,
                  );
                },
                child: const Text('Open Form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();

    expect(find.text('Add Teaching Skill'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Programming').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter Development'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Skill'));
    await tester.pumpAndSettle();

    expect(submittedSkill, isNotNull);
    expect(submittedSkill!.name, 'Flutter Development');
    expect(submittedSkill!.category, 'Programming');
    expect(submittedSkill!.experience, 'Intermediate');
    expect(submittedSkill!.teachingExperience, '1 year');
    expect(submittedSkill!.description, 'Flutter app development');
    expect(submittedSkill!.teachingMode, 'Both');
    expect(submittedSkill!.availability, 'Weekends');
    expect(submittedSkill!.sessionDuration, '1 hour');
  });

  testWidgets('SkillsManagementView renders body and bottom bar without overflow on phone', (
    WidgetTester tester,
  ) async {
    final skillsController = SkillsController(autoLoad: false);
    skillsController.teachingSkills.add(
      const SkillModel(
        id: 't1',
        name: 'Flutter Development',
        category: 'Programming',
        experience: 'Intermediate',
        teachingExperience: '1 year',
        description: 'Flutter app development',
        teachingMode: 'Both',
        availability: 'Weekends',
        sessionDuration: '1 hour',
      ),
    );
    skillsController.learningSkills.add(
      const SkillModel(
        id: 'l1',
        name: 'Guitar',
        category: 'Music',
        experience: 'Beginner',
        teachingExperience: 'N/A',
        description: 'Acoustic chords and strumming',
        teachingMode: 'Online',
        availability: 'Evenings',
        sessionDuration: '45 mins',
      ),
    );
    Get.put<SkillsController>(skillsController);
    addTearDown(() => Get.delete<SkillsController>());

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(360, 640)),
        child: GetMaterialApp(
          theme: AppTheme.light,
          home: const SkillsManagementView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skills Management'), findsOneWidget);
    expect(find.text('Teaching (1)'), findsOneWidget);
    expect(find.text('Learning (1)'), findsOneWidget);
    expect(find.text('Skill Categories'), findsOneWidget);
    expect(find.text('Flutter Development'), findsOneWidget);
    expect(find.text('Suggest'), findsOneWidget);
    expect(find.text('Add Teaching'), findsOneWidget);

    await tester.tap(find.text('Learning (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Guitar'), findsOneWidget);
    expect(find.text('Add Learning'), findsOneWidget);
  });

  testWidgets('SkillFormSheet edit mode renders without duplicate fields and saves changes', (
    WidgetTester tester,
  ) async {
    const existing = SkillModel(
      id: 'legacy_flutter',
      name: 'Flutter Development',
      category: 'Programming',
      experience: 'Intermediate',
      teachingExperience: '1 year',
      description: 'Flutter app development',
      teachingMode: 'Both',
      availability: 'Weekends',
      sessionDuration: '1 hour',
    );
    SkillModel? updatedSkill;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  updatedSkill = await showSkillFormSheet(
                    context,
                    isTeaching: true,
                    existingSkill: existing,
                    isEditing: true,
                  );
                },
                child: const Text('Edit'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Skill'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    // Ensure no duplicate field labels appear
    expect(find.text('Teaching Experience *'), findsOneWidget);
    expect(find.text('Availability *'), findsOneWidget);
    expect(find.text('Session Duration *'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Online'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Online'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(updatedSkill, isNotNull);
    expect(updatedSkill!.id, 'legacy_flutter');
    expect(updatedSkill!.teachingMode, 'Online');
    expect(updatedSkill!.availability, 'Weekends');
    expect(updatedSkill!.sessionDuration, '1 hour');
  });

  test('ExploreQueryParser and ExploreEngine filter, match, and sort candidates', () {
    expect(
      AppPages.routes.map((p) => p.name),
      contains(AppRoutes.explore),
    );

    final parsedNear = ExploreQueryParser.parse('Flutter developers near me');
    expect(parsedNear.terms, ['flutter']);
    expect(parsedNear.nearMe, isTrue);

    expect(ExploreQueryParser.parse('UI/UX designers').terms, ['ui/ux']);
    expect(ExploreQueryParser.parse('People teaching Python').terms, ['python']);
    expect(ExploreQueryParser.parse('Guitar lessons').terms, ['guitar']);
    expect(
      ExploreQueryParser.parse('Photography mentors').terms,
      ['photography'],
    );

    final me = UserModel(
      uid: 'me',
      fullName: 'Current User',
      email: 'me@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(
        city: 'Ahmedabad',
        country: 'India',
        latitude: 23.0225,
        longitude: 72.5714,
      ),
      teachingSkills: [
        const SkillModel(
          id: 'my_t1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Advanced',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'my_l1',
          name: 'Flutter Development',
          category: 'Programming',
          experience: 'Beginner',
        ).toMap(),
      ],
    );

    final nearMentor = UserModel(
      uid: 'u1',
      fullName: 'Aarav Patel',
      email: 'aarav@example.com',
      authProvider: 'email',
      createdAt: DateTime(2026, 10, 1),
      location: UserModel.buildLocationMap(
        city: 'Ahmedabad',
        country: 'India',
        latitude: 23.0350, // ~1.8 km away
        longitude: 72.5800,
      ),
      statistics: const ProfileStatistics(averageRating: 4.8, ratingCount: 14),
      teachingSkills: [
        const SkillModel(
          id: 's1',
          name: 'Flutter Development',
          category: 'Programming',
          experience: 'Expert',
          teachingMode: 'Both',
          availability: 'Weekends',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Beginner',
        ).toMap(),
      ],
    );

    final farMentor = UserModel(
      uid: 'u2',
      fullName: 'Maya Rao',
      email: 'maya@example.com',
      authProvider: 'email',
      createdAt: DateTime(2026, 11, 20),
      location: UserModel.buildLocationMap(
        city: 'Mumbai',
        country: 'India',
        latitude: 19.0760,
        longitude: 72.8777,
      ),
      statistics: const ProfileStatistics(averageRating: 4.9, ratingCount: 20),
      teachingSkills: [
        const SkillModel(
          id: 's2',
          name: 'Guitar',
          category: 'Music',
          experience: 'Intermediate',
          teachingMode: 'Online',
          availability: 'Today',
        ).toMap(),
      ],
    );

    final allUsers = [me, nearMentor, farMentor];

    // Best match ranks reciprocal Flutter match first and excludes self
    final bestMatches = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      sort: ExploreSortOption.bestMatch,
    );
    expect(bestMatches.length, 2);
    expect(bestMatches.first.user.uid, 'u1');
    expect(bestMatches.first.isReciprocalMatch, isTrue);

    // Distance filter 5 km keeps only nearMentor
    final within5Km = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      filters: const ExploreFilterState(distanceKm: 5),
    );
    expect(within5Km.map((c) => c.user.uid), ['u1']);

    // Rating 4.5+, Session Offline, Category Programming
    final filteredProgramming = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      filters: const ExploreFilterState(
        minRating: 4.5,
        sessionType: 'Offline',
        category: 'Programming',
        availability: 'Weekends',
        experience: 'Expert',
      ),
    );
    expect(filteredProgramming.map((c) => c.user.uid), ['u1']);

    // Highest rated & Recently joined put Maya first
    final highestRated = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      sort: ExploreSortOption.highestRated,
    );
    expect(highestRated.first.user.uid, 'u2');

    final recentlyJoined = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      sort: ExploreSortOption.recentlyJoined,
    );
    expect(recentlyJoined.first.user.uid, 'u2');

    // Search "Guitar lessons" finds Maya
    final guitarSearch = ExploreEngine.discover(
      allUsers: allUsers,
      currentUser: me,
      query: 'Guitar lessons',
    );
    expect(guitarSearch.map((c) => c.user.uid), ['u2']);
  });

  testWidgets('ExploreView renders search, filters, mentor cards, and detail sheet', (
    WidgetTester tester,
  ) async {
    final exploreController = ExploreController(autoLoad: false);
    exploreController.currentUser.value = UserModel(
      uid: 'me',
      fullName: 'Current User',
      email: 'me@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(city: 'Ahmedabad', country: 'India'),
      learningSkills: [
        const SkillModel(
          id: 'my_l1',
          name: 'Flutter Development',
          category: 'Programming',
          experience: 'Beginner',
        ).toMap(),
      ],
    );
    exploreController.allUsers.assignAll([
      UserModel(
        uid: 'u1',
        fullName: 'Aarav Patel',
        email: 'aarav@example.com',
        authProvider: 'email',
        bio: 'Senior mobile engineer passionate about teaching Flutter.',
        location: UserModel.buildLocationMap(city: 'Ahmedabad', country: 'India'),
        statistics: const ProfileStatistics(averageRating: 4.8, ratingCount: 10),
        teachingSkills: [
          const SkillModel(
            id: 's1',
            name: 'Flutter Development',
            category: 'Programming',
            experience: 'Expert',
            teachingExperience: '3+ years',
            description: 'Flutter app development',
            teachingMode: 'Both',
            availability: 'Weekends',
            sessionDuration: '1 hour',
          ).toMap(),
        ],
      ),
    ]);
    Get.put<ExploreController>(exploreController);
    addTearDown(() => Get.delete<ExploreController>());

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(360, 640)),
        child: GetMaterialApp(
          theme: AppTheme.light,
          home: const ExploreView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explore Skills'), findsOneWidget);
    expect(find.text('1 skill partner found'), findsOneWidget);
    expect(find.text('Aarav Patel'), findsOneWidget);
    expect(find.text('Flutter developers near me'), findsOneWidget);

    await tester.tap(find.text('View Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Skill Partner Profile'), findsOneWidget);
    expect(find.text('Skills They Teach'), findsOneWidget);
  });

  test('SmartMatchingEngine scores complementary skills with weighted formula', () {
    const breakdown = MatchScoreBreakdown(
      skillScore: 100,
      locationScore: 80,
      experienceScore: 60,
      availabilityScore: 100,
      ratingScore: 50,
    );
    // 0.40*100 + 0.20*80 + 0.15*60 + 0.15*100 + 0.10*50 = 40 + 16 + 9 + 15 + 5 = 85
    expect(breakdown.totalScore, closeTo(85.0, 0.001));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(
        city: 'Ahmedabad',
        country: 'India',
        latitude: 23.0225,
        longitude: 72.5714,
      ),
      teachingSkills: [
        const SkillModel(
          id: 't-flutter',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Intermediate',
          teachingExperience: '2 years',
          description: 'Cross-platform Flutter apps',
          teachingMode: 'Both',
          availability: 'Weekends',
          sessionDuration: '1 hour',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l-uiux',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Beginner',
          teachingMode: 'Both',
          availability: 'Weekends',
        ).toMap(),
      ],
    );

    final sophia = UserModel(
      uid: 'sophia',
      fullName: 'Sophia Chen',
      email: 'sophia@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(
        city: 'Ahmedabad',
        country: 'India',
        latitude: 23.0300,
        longitude: 72.5800,
      ),
      teachingSkills: [
        const SkillModel(
          id: 's-uiux',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Intermediate',
          teachingExperience: '3 years',
          description: 'Figma systems and prototypes',
          teachingMode: 'Both',
          availability: 'Weekends',
          sessionDuration: '1 hour',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 's-flutter',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Beginner',
          teachingMode: 'Both',
          availability: 'Weekends',
        ).toMap(),
      ],
      statistics: const ProfileStatistics(
        averageRating: 4.9,
        totalSessionsCompleted: 10,
      ),
    );

    final oneWayMentor = UserModel(
      uid: 'liam',
      fullName: 'Liam OneWay',
      email: 'liam@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(
        city: 'Mumbai',
        country: 'India',
      ),
      teachingSkills: [
        const SkillModel(
          id: 'l-teach-ui',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Expert',
          teachingMode: 'Online',
          availability: 'Weekdays',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l-learn-piano',
          name: 'Piano',
          category: 'Music',
          experience: 'Beginner',
        ).toMap(),
      ],
    );

    final results = SmartMatchingEngine.recommend(
      currentUser: apurv,
      candidates: [apurv, oneWayMentor, sophia],
    );

    expect(results.length, 2);
    expect(results.first.partner.uid, 'sophia');
    expect(results.first.isPerfectMatch, isTrue);
    expect(results.first.matchTierLabel, 'Perfect Skill Match');
    expect(results.first.score, greaterThan(results.last.score));
    expect(results.last.partner.uid, 'liam');
    expect(results.last.isPerfectMatch, isFalse);

    final perfectOnly = SmartMatchingEngine.recommend(
      currentUser: apurv,
      candidates: [apurv, oneWayMentor, sophia],
      perfectMatchesOnly: true,
    );
    expect(perfectOnly.length, 1);
    expect(perfectOnly.single.partner.uid, 'sophia');
  });

  test('SwapModel requires both users to accept before swap is active', () {
    const pendingSwap = SwapModel(
      id: 'swap-1',
      requesterUid: 'apurv',
      recipientUid: 'sophia',
      participants: ['apurv', 'sophia'],
      requesterName: 'Apurv Patel',
      recipientName: 'Sophia Chen',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 94.0,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.pending,
    );

    expect(pendingSwap.isPending, isTrue);
    expect(pendingSwap.isBothAccepted, isFalse);
    expect(pendingSwap.isConfirmedActive, isFalse);
    expect(pendingSwap.isIncomingFor('sophia'), isTrue);
    expect(pendingSwap.isOutgoingFor('apurv'), isTrue);

    const activeNotAcceptedByRecipient = SwapModel(
      id: 'swap-2',
      requesterUid: 'apurv',
      recipientUid: 'sophia',
      participants: ['apurv', 'sophia'],
      requesterName: 'Apurv Patel',
      recipientName: 'Sophia Chen',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 94.0,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.active,
    );
    expect(activeNotAcceptedByRecipient.isConfirmedActive, isFalse);

    const confirmedSwap = SwapModel(
      id: 'swap-3',
      requesterUid: 'apurv',
      recipientUid: 'sophia',
      participants: ['apurv', 'sophia'],
      requesterName: 'Apurv Patel',
      recipientName: 'Sophia Chen',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 94.0,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.active,
    );
    expect(confirmedSwap.isBothAccepted, isTrue);
    expect(confirmedSwap.isConfirmedActive, isTrue);
  });

  test('AppPages registers matches route', () {
    expect(
      AppPages.routes.any((page) => page.name == AppRoutes.matches),
      isTrue,
    );
  });

  testWidgets('MatchesView separates recommendations, pending requests, and active swaps',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(city: 'Ahmedabad', country: 'India'),
      teachingSkills: [
        const SkillModel(
          id: 't-1',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Intermediate',
          teachingMode: 'Online',
          availability: 'Weekends',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l-1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Beginner',
          teachingMode: 'Online',
          availability: 'Weekends',
        ).toMap(),
      ],
    );

    final sophia = UserModel(
      uid: 'sophia',
      fullName: 'Sophia Chen',
      email: 'sophia@example.com',
      authProvider: 'email',
      location: UserModel.buildLocationMap(city: 'Ahmedabad', country: 'India'),
      teachingSkills: [
        const SkillModel(
          id: 's-1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Intermediate',
          teachingMode: 'Online',
          availability: 'Weekends',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 's-2',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Beginner',
          teachingMode: 'Online',
          availability: 'Weekends',
        ).toMap(),
      ],
    );

    const incomingPending = SwapModel(
      id: 'swap-pending',
      requesterUid: 'sophia',
      recipientUid: 'apurv',
      participants: ['sophia', 'apurv'],
      requesterName: 'Sophia Chen',
      recipientName: 'Apurv Patel',
      requesterOffersSkill: 'UI/UX Design',
      recipientOffersSkill: 'Flutter',
      matchScore: 92,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.pending,
    );

    const confirmedSwap = SwapModel(
      id: 'swap-active',
      requesterUid: 'apurv',
      recipientUid: 'maya',
      participants: ['apurv', 'maya'],
      requesterName: 'Apurv Patel',
      recipientName: 'Maya Lin',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'Guitar',
      matchScore: 88,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.active,
    );

    final matchesController = MatchesController(autoLoad: false);
    matchesController.currentUser.value = apurv;
    matchesController.allUsers.assignAll([apurv, sophia]);
    matchesController.userSwaps.assignAll(const [incomingPending, confirmedSwap]);
    Get.put<MatchesController>(matchesController);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const MatchesView(embedded: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Smart Matches'), findsOneWidget);
    expect(find.text('For You (1)'), findsOneWidget);
    expect(find.text('Requests (1)'), findsOneWidget);
    expect(find.text('Active (1)'), findsOneWidget);
    expect(find.text('Sophia Chen'), findsOneWidget);
    expect(find.text('Perfect Skill Match'), findsOneWidget);

    final breakdownFinder = find.text('Match Score Breakdown (S · L · E · A · R)');
    await tester.ensureVisible(breakdownFinder);
    await tester.tap(breakdownFinder);
    await tester.pumpAndSettle();
    expect(find.text('Skills (40%)'), findsOneWidget);
    expect(find.text('Location (20%)'), findsOneWidget);

    final requestsTab = find.text('Requests (1)');
    await tester.ensureVisible(requestsTab);
    await tester.tap(requestsTab);
    await tester.pumpAndSettle();
    expect(find.text('Accept Swap'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);

    final activeTab = find.text('Active (1)');
    await tester.ensureVisible(activeTab);
    await tester.tap(activeTab);
    await tester.pumpAndSettle();
    expect(find.text('Maya Lin'), findsOneWidget);
    expect(find.text('Accepted · 2 hours'), findsOneWidget);
  });

  test('ConversationModel and UserPresenceModel compute IDs, typing, blocks, and status', () {
    expect(
      ConversationModel.buildConversationId('sophia', 'apurv'),
      'apurv_sophia',
    );
    expect(
      ConversationModel.buildConversationId('apurv', 'sophia'),
      'apurv_sophia',
    );

    final now = DateTime(2026, 12, 2, 22, 30);
    final conv = ConversationModel(
      id: 'apurv_sophia',
      participants: const ['apurv', 'sophia'],
      participantProfiles: const {
        'apurv': ConversationParticipantInfo(fullName: 'Apurv Patel'),
        'sophia': ConversationParticipantInfo(fullName: 'Sophia Chen'),
      },
      unreadCounts: const {'apurv': 2, 'sophia': 0},
      typingUpdatedAt: {
        'sophia': now.subtract(const Duration(seconds: 2)),
      },
      blockedBy: const ['apurv'],
      lastMessageText: 'Let us swap Flutter for UI/UX',
      lastMessageAt: now,
    );

    expect(conv.partnerUid('apurv'), 'sophia');
    expect(conv.partnerName('apurv'), 'Sophia Chen');
    expect(conv.unreadCountFor('apurv'), 2);
    expect(conv.isPartnerTyping('apurv', now: now), isTrue);
    expect(
      conv.isPartnerTyping('apurv', now: now.add(const Duration(seconds: 10))),
      isFalse,
    );
    expect(conv.isBlocked, isTrue);
    expect(conv.isBlockedByMe('apurv'), isTrue);
    expect(conv.isBlockedByPartner('apurv'), isFalse);

    final online = UserPresenceModel(
      uid: 'sophia',
      isOnline: true,
      lastSeen: now.subtract(const Duration(minutes: 1)),
    );
    expect(online.statusText(now: now), 'Online');

    final offline = UserPresenceModel(
      uid: 'sophia',
      isOnline: false,
      lastSeen: now.subtract(const Duration(minutes: 12)),
    );
    expect(offline.statusText(now: now), 'Last seen 12m ago');
  });

  test('AppPages registers chat inbox and chat room routes', () {
    expect(
      AppPages.routes.any((page) => page.name == AppRoutes.chats),
      isTrue,
    );
    expect(
      AppPages.routes.any((page) => page.name == AppRoutes.chatRoom),
      isTrue,
    );
  });

  testWidgets('ChatListView renders conversations, unread badge, typing state, and search',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
    );

    final controller = ChatListController(autoLoad: false);
    controller.currentUser.value = apurv;
    controller.conversations.assignAll([
      ConversationModel(
        id: 'apurv_sophia',
        participants: const ['apurv', 'sophia'],
        participantProfiles: const {
          'apurv': ConversationParticipantInfo(fullName: 'Apurv Patel'),
          'sophia': ConversationParticipantInfo(fullName: 'Sophia Chen'),
        },
        unreadCounts: const {'apurv': 3},
        typingUpdatedAt: {'sophia': DateTime.now()},
        lastMessageText: 'Sounds great!',
        lastMessageAt: DateTime.now(),
      ),
    ]);
    controller.presenceByUid['sophia'] = UserPresenceModel(
      uid: 'sophia',
      isOnline: true,
      lastSeen: DateTime.now(),
    );
    Get.put<ChatListController>(controller);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const ChatListView(embedded: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Sophia Chen'), findsOneWidget);
    expect(find.text('Typing...'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Nonexistent');
    await tester.pumpAndSettle();
    expect(find.text('No matching chats'), findsOneWidget);
  });

  testWidgets('ChatRoomView renders presence, messages, receipts, swap request, and compose',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
      teachingSkills: [
        const SkillModel(
          id: 't1',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Intermediate',
        ).toMap(),
      ],
    );
    final sophia = UserModel(
      uid: 'sophia',
      fullName: 'Sophia Chen',
      email: 'sophia@example.com',
      authProvider: 'email',
      teachingSkills: [
        const SkillModel(
          id: 's1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Intermediate',
        ).toMap(),
      ],
    );

    const swapProposal = SwapModel(
      id: 'swap-chat-1',
      requesterUid: 'sophia',
      recipientUid: 'apurv',
      participants: ['sophia', 'apurv'],
      requesterName: 'Sophia Chen',
      recipientName: 'Apurv Patel',
      requesterOffersSkill: 'UI/UX Design',
      recipientOffersSkill: 'Flutter',
      matchScore: 95,
      requesterAccepted: true,
      recipientAccepted: false,
      status: SwapStatus.pending,
    );

    final roomController = ChatRoomController(autoLoad: false);
    roomController.conversationId = 'apurv_sophia';
    roomController.currentUser.value = apurv;
    roomController.partnerUser.value = sophia;
    roomController.partnerPresence.value = UserPresenceModel(
      uid: 'sophia',
      isOnline: true,
      lastSeen: DateTime.now(),
    );
    roomController.partnerSwaps.assignAll([swapProposal]);
    roomController.messages.assignAll([
      ChatMessageModel(
        id: 'm3',
        conversationId: 'apurv_sophia',
        senderUid: 'sophia',
        recipientUid: 'apurv',
        type: ChatMessageType.swapRequest,
        swapId: 'swap-chat-1',
        swapOfferSkill: 'UI/UX Design',
        swapRequestSkill: 'Flutter',
        swapMatchScore: 95,
        text: 'Ready to start this weekend?',
        createdAt: DateTime.now(),
      ),
      ChatMessageModel(
        id: 'm2',
        conversationId: 'apurv_sophia',
        senderUid: 'apurv',
        recipientUid: 'sophia',
        type: ChatMessageType.text,
        text: 'Yes! I need feedback on my Figma portfolio.',
        isRead: true,
        createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
      ChatMessageModel(
        id: 'm1',
        conversationId: 'apurv_sophia',
        senderUid: 'sophia',
        recipientUid: 'apurv',
        type: ChatMessageType.text,
        text: 'Hi Apurv! Want to learn UI/UX basics?',
        isRead: true,
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
    ]);
    Get.put<ChatRoomController>(roomController);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const ChatRoomView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sophia Chen'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Yes! I need feedback on my Figma portfolio.'), findsOneWidget);
    expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);
    expect(find.text('Accept Swap'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Sent a quick reply!',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Sent a quick reply!'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Block User'), findsOneWidget);
    expect(find.text('Report User'), findsOneWidget);
  });

  test('SwapStatus supports all 8 Module 7 statuses, meanings, and lifecycle helpers', () {
    expect(SwapStatus.labelFor(SwapStatus.pending), 'Pending');
    expect(SwapStatus.meaningFor(SwapStatus.pending), 'Waiting for response');
    expect(SwapStatus.labelFor(SwapStatus.accepted), 'Accepted');
    expect(SwapStatus.meaningFor(SwapStatus.accepted), 'Both users agreed');
    expect(SwapStatus.labelFor(SwapStatus.scheduled), 'Scheduled');
    expect(
      SwapStatus.meaningFor(SwapStatus.scheduled),
      'Session date confirmed',
    );
    expect(SwapStatus.labelFor(SwapStatus.inProgress), 'In Progress');
    expect(
      SwapStatus.meaningFor(SwapStatus.inProgress),
      'Learning session started',
    );
    expect(SwapStatus.labelFor(SwapStatus.completed), 'Completed');
    expect(
      SwapStatus.meaningFor(SwapStatus.completed),
      'Both sides completed',
    );
    expect(SwapStatus.labelFor(SwapStatus.rejected), 'Rejected');
    expect(SwapStatus.meaningFor(SwapStatus.rejected), 'Request declined');
    expect(SwapStatus.labelFor(SwapStatus.cancelled), 'Cancelled');
    expect(SwapStatus.meaningFor(SwapStatus.cancelled), 'Swap cancelled');
    expect(SwapStatus.labelFor(SwapStatus.disputed), 'Disputed');
    expect(SwapStatus.meaningFor(SwapStatus.disputed), 'User raised an issue');

    // Legacy status normalization
    expect(SwapStatus.normalize(SwapStatus.active), SwapStatus.accepted);
    expect(SwapStatus.normalize(SwapStatus.declined), SwapStatus.rejected);

    const activeSwap = SwapModel(
      id: 's1',
      requesterUid: 'u1',
      recipientUid: 'u2',
      participants: ['u1', 'u2'],
      requesterName: 'Apurv',
      recipientName: 'Sophia',
      requesterOffersSkill: 'Flutter Development',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 92,
      sessionDuration: '2 hours',
      exchangeType: SwapExchangeTypes.direct,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.inProgress,
    );
    expect(activeSwap.isConfirmedActive, isTrue);
    expect(activeSwap.isHistoryItem, isFalse);

    const completedSwap = SwapModel(
      id: 's2',
      requesterUid: 'u1',
      recipientUid: 'u2',
      participants: ['u1', 'u2'],
      requesterName: 'Apurv',
      recipientName: 'Sophia',
      requesterOffersSkill: 'Flutter Development',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 92,
      requesterAccepted: true,
      recipientAccepted: true,
      requesterCompleted: true,
      recipientCompleted: true,
      status: SwapStatus.completed,
    );
    expect(completedSwap.isCompleted, isTrue);
    expect(completedSwap.isHistoryItem, isTrue);
  });

  test('AppPages registers swaps management route', () {
    expect(
      AppPages.routes.any((page) => page.name == AppRoutes.swaps),
      isTrue,
    );
  });

  testWidgets(
      'SwapsView renders tabs, statuses, history filters, and details sheet',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
    );

    final activeSwap = SwapModel(
      id: 'swap-active-1',
      requesterUid: 'apurv',
      recipientUid: 'sophia',
      participants: const ['apurv', 'sophia'],
      requesterName: 'Apurv Patel',
      recipientName: 'Sophia Chen',
      requesterOffersSkill: 'Flutter Development',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 94,
      sessionDuration: '2 hours',
      exchangeType: SwapExchangeTypes.direct,
      sessionMode: SwapSessionModes.online,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.scheduled,
      scheduledAt: DateTime(2026, 12, 10, 18, 0),
      statusHistory: [
        SwapHistoryEntry(
          status: SwapStatus.pending,
          actorUid: 'apurv',
          note: 'Created swap request',
          timestamp: DateTime(2026, 12, 6, 10, 0),
        ),
        SwapHistoryEntry(
          status: SwapStatus.scheduled,
          actorUid: 'sophia',
          note: 'Scheduled Online session',
          timestamp: DateTime(2026, 12, 6, 12, 0),
        ),
      ],
    );

    const completedSwap = SwapModel(
      id: 'swap-hist-1',
      requesterUid: 'maya',
      recipientUid: 'apurv',
      participants: ['maya', 'apurv'],
      requesterName: 'Maya Lin',
      recipientName: 'Apurv Patel',
      requesterOffersSkill: 'Figma Prototyping',
      recipientOffersSkill: 'Dart State Management',
      matchScore: 88,
      sessionDuration: '1 hour',
      exchangeType: SwapExchangeTypes.mentoring,
      requesterAccepted: true,
      recipientAccepted: true,
      requesterCompleted: true,
      recipientCompleted: true,
      status: SwapStatus.completed,
    );

    const disputedSwap = SwapModel(
      id: 'swap-hist-2',
      requesterUid: 'apurv',
      recipientUid: 'liam',
      participants: ['apurv', 'liam'],
      requesterName: 'Apurv Patel',
      recipientName: 'Liam Novak',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'Python',
      matchScore: 78,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.disputed,
      disputedByUid: 'apurv',
      disputeReason: 'Session partner did not attend',
    );

    final swapsController = SwapsController(autoLoad: false);
    swapsController.currentUser.value = apurv;
    swapsController.allSwaps.assignAll([activeSwap, completedSwap, disputedSwap]);
    Get.put<SwapsController>(swapsController);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const SwapsView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Swap Management'), findsOneWidget);
    expect(find.text('Sophia Chen'), findsOneWidget);
    expect(find.text('Flutter Development'), findsOneWidget);
    expect(find.text('UI/UX Design'), findsOneWidget);
    expect(find.text('2 hours'), findsOneWidget);
    expect(find.text('Direct exchange'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);

    // Open Swap Details & Timeline sheet
    await tester.tap(find.text('Sophia Chen'));
    await tester.pumpAndSettle();
    expect(find.text('Swap Details & History'), findsOneWidget);
    expect(find.text('Swap Timeline'), findsOneWidget);
    await tester.tap(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byIcon(Icons.close_rounded),
          )
          .first,
    );
    await tester.pumpAndSettle();

    // Switch to History tab & filter by Disputed
    await tester.tap(find.text('History (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Maya Lin'), findsOneWidget);
    expect(find.text('Liam Novak'), findsOneWidget);

    final disputedFilter = find.text('Disputed').first;
    await tester.ensureVisible(disputedFilter);
    await tester.tap(disputedFilter);
    await tester.pumpAndSettle();
    expect(find.text('Liam Novak'), findsOneWidget);
    expect(find.text('Maya Lin'), findsNothing);
  });

  testWidgets('SwapRequestDialog renders swap fields, duration, exchange type, and Pending preview',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final me = UserModel(
      uid: 'u1',
      fullName: 'Apurv Patel',
      email: 'apurv@example.com',
      authProvider: 'email',
      teachingSkills: [
        const SkillModel(
          id: 't1',
          name: 'Flutter Development',
          category: 'Programming',
          experience: 'Intermediate',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Beginner',
        ).toMap(),
      ],
    );
    final partner = UserModel(
      uid: 'u2',
      fullName: 'Sophia Chen',
      email: 'sophia@example.com',
      authProvider: 'email',
      teachingSkills: [
        const SkillModel(
          id: 't2',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Advanced',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l2',
          name: 'Flutter Development',
          category: 'Programming',
          experience: 'Beginner',
        ).toMap(),
      ],
    );
    final match = SmartMatchingEngine.evaluatePair(
      currentUser: me,
      partner: partner,
    );

    SwapRequestDraft? captured;
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  captured = await showSwapRequestDialog(
                    context,
                    currentUser: me,
                    match: match,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('YOU OFFER'), findsOneWidget);
    expect(find.text('YOU WANT'), findsOneWidget);
    expect(find.text('Flutter Development'), findsWidgets);
    expect(find.text('UI/UX Design'), findsWidgets);
    expect(find.text('2 hours · Direct exchange'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    await tester.tap(find.text('Send Request'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.skillYouOffer, 'Flutter Development');
    expect(captured!.skillYouWant, 'UI/UX Design');
    expect(captured!.sessionDuration, '2 hours');
    expect(captured!.exchangeType, SwapExchangeTypes.direct);
  });

  test('SessionModel, availability, Google Meet URL, and conflict detection work', () {
    final start = DateTime(2026, 11, 30, 17, 0);
    final end = DateTime(2026, 11, 30, 18, 0);
    final session = SessionModel(
      id: 'sess-1',
      swapId: 'swap-1',
      participants: const ['apurv', 'sophia'],
      teacherUid: 'apurv',
      teacherName: 'Apurv',
      learnerUid: 'sophia',
      learnerName: 'Sophia',
      skillName: 'Flutter',
      durationMinutes: 60,
      startTime: start,
      endTime: end,
      mode: SessionMeetingMode.online,
      meetingLink: 'https://meet.google.com/abc-defg-hij',
      reminderMinutesBefore: 30,
      status: SessionStatus.scheduled,
    );

    expect(session.formattedDate, '30 November 2026');
    expect(session.formattedTimeRange, '5:00 PM – 6:00 PM');
    expect(session.statusLabel, 'Scheduled');
    expect(session.durationLabel, '1 hour');
    expect(session.reminderLabel, '30 mins before');

    expect(
      GoogleMeetHelper.isGoogleMeetUrl('https://meet.google.com/abc-defg-hij'),
      isTrue,
    );
    expect(
      GoogleMeetHelper.normalizeMeetingUrl('meet.google.com/abc-defg-hij'),
      'https://meet.google.com/abc-defg-hij',
    );
    expect(GoogleMeetHelper.isValidMeetingUrl('not a url'), isFalse);

    // 30 Nov 2026 is a Monday -> Weekdays available, Weekends unavailable
    expect(
      SessionAvailabilityHelper.isDateAvailable(
        DateTime(2026, 11, 30),
        availability: 'Weekdays',
        now: DateTime(2026, 11, 29),
      ),
      isTrue,
    );
    expect(
      SessionAvailabilityHelper.isDateAvailable(
        DateTime(2026, 11, 30),
        availability: 'Weekends',
        now: DateTime(2026, 11, 29),
      ),
      isFalse,
    );

    // Overlap check: 17:30-18:30 overlaps 17:00-18:00; 18:00-19:00 does not
    expect(
      SessionAvailabilityHelper.hasConflict(
        startTime: DateTime(2026, 11, 30, 17, 30),
        endTime: DateTime(2026, 11, 30, 18, 30),
        existingSessions: [session],
      ),
      isTrue,
    );
    expect(
      SessionAvailabilityHelper.hasConflict(
        startTime: DateTime(2026, 11, 30, 18, 0),
        endTime: DateTime(2026, 11, 30, 19, 0),
        existingSessions: [session],
      ),
      isFalse,
    );
  });

  test('AppPages registers sessions scheduling route', () {
    expect(
      AppPages.routes.any((page) => page.name == AppRoutes.sessions),
      isTrue,
    );
  });

  testWidgets('SessionsView renders calendar, scheduled session, Google Meet link, and tabs',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apurv = UserModel(
      uid: 'apurv',
      fullName: 'Apurv',
      email: 'apurv@example.com',
      authProvider: 'email',
    );

    final scheduled = SessionModel(
      id: 'sess-ui-1',
      swapId: 'swap-ui-1',
      participants: const ['apurv', 'sophia'],
      teacherUid: 'apurv',
      teacherName: 'Apurv',
      learnerUid: 'sophia',
      learnerName: 'Sophia',
      skillName: 'Flutter',
      durationMinutes: 60,
      startTime: DateTime(2026, 12, 30, 17, 0),
      endTime: DateTime(2026, 12, 30, 18, 0),
      mode: SessionMeetingMode.online,
      meetingLink: 'https://meet.google.com/abc-defg-hij',
      reminderMinutesBefore: 30,
      status: SessionStatus.scheduled,
    );

    final completed = SessionModel(
      id: 'sess-ui-2',
      swapId: 'swap-ui-2',
      participants: const ['sophia', 'apurv'],
      teacherUid: 'sophia',
      teacherName: 'Sophia',
      learnerUid: 'apurv',
      learnerName: 'Apurv',
      skillName: 'UI/UX Design',
      durationMinutes: 60,
      startTime: DateTime(2026, 11, 20, 15, 0),
      endTime: DateTime(2026, 11, 20, 16, 0),
      mode: SessionMeetingMode.offline,
      locationNote: 'City Library Study Room 2',
      status: SessionStatus.completed,
    );

    final controller = SessionsController(autoLoad: false);
    controller.currentUser.value = apurv;
    controller.selectDate(DateTime(2026, 12, 30));
    controller.allSessions.assignAll([scheduled, completed]);
    Get.put<SessionsController>(controller);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const SessionsView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Session Scheduling'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Flutter'), findsWidgets);
    expect(find.text('30 December 2026'), findsOneWidget);
    expect(find.text('5:00 PM – 6:00 PM'), findsOneWidget);
    expect(find.text('Join Google Meet'), findsOneWidget);

    await tester.tap(find.text('History (1)'));
    await tester.pumpAndSettle();
    expect(find.text('UI/UX Design'), findsWidgets);
    expect(find.text('City Library Study Room 2'), findsOneWidget);
  });

  testWidgets('ScheduleSessionSheet captures date, slot, duration, mode, Meet link, and reminder',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const swap = SwapModel(
      id: 'swap-sched-1',
      requesterUid: 'apurv',
      recipientUid: 'sophia',
      participants: ['apurv', 'sophia'],
      requesterName: 'Apurv',
      recipientName: 'Sophia',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 94,
      sessionDuration: '1 hour',
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.accepted,
    );

    ScheduleSessionResult? captured;
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  captured = await showScheduleSessionSheet(
                    context,
                    myUid: 'apurv',
                    availableSwaps: const [swap],
                    existingSessions: const [],
                    initialSwap: swap,
                  );
                },
                child: const Text('Schedule Now'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Schedule Now'));
    await tester.pumpAndSettle();

    expect(find.text('Schedule Swap Session'), findsOneWidget);
    expect(find.text('Session Summary'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'https://meet.google.com/xyz-abcd-efg',
    );
    await tester.pumpAndSettle();

    final confirmBtn = find.text('Confirm Session Schedule');
    await tester.ensureVisible(confirmBtn);
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.teacherUid, 'apurv');
    expect(captured!.learnerUid, 'sophia');
    expect(captured!.skillName, 'Flutter');
    expect(captured!.mode, SessionMeetingMode.online);
    expect(captured!.meetingLink, 'https://meet.google.com/xyz-abcd-efg');
    expect(captured!.reminderMinutesBefore, 30);
  });

  test('SmartMatchingEngine matches Teacher<->Teacher peers and SwapModel tracks mentorship roles', () {
    final teacherA = UserModel(
      uid: 'ta',
      fullName: 'Apurv',
      email: 'a@example.com',
      authProvider: 'email',
      roles: const [UserRoles.teacher],
      activeRole: UserRoles.teacher,
      teachingSkills: [
        const SkillModel(
          id: 't1',
          name: 'Flutter',
          category: 'Programming',
          experience: 'Advanced',
        ).toMap(),
      ],
    );
    final teacherB = UserModel(
      uid: 'tb',
      fullName: 'Sophia',
      email: 'b@example.com',
      authProvider: 'email',
      roles: const [UserRoles.teacher],
      activeRole: UserRoles.teacher,
      teachingSkills: [
        const SkillModel(
          id: 't2',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Advanced',
        ).toMap(),
      ],
    );

    final matches = SmartMatchingEngine.recommend(
      currentUser: teacherA,
      candidates: [teacherB],
    );
    expect(matches.length, 1);
    expect(matches.first.matchTierLabel, 'Peer Teacher Exchange');
    expect(matches.first.primaryPair?.youTeach.name, 'Flutter');
    expect(matches.first.primaryPair?.youLearn.name, 'UI/UX Design');

    const oneWayMentorship = SwapModel(
      id: 'swap-mentorship',
      requesterUid: 'learner1',
      recipientUid: 'teacher1',
      participants: ['learner1', 'teacher1'],
      requesterName: 'Liam',
      recipientName: 'Apurv',
      requesterOffersSkill: '',
      recipientOffersSkill: 'Flutter',
      matchScore: 70,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.accepted,
    );
    expect(oneWayMentorship.isOneWayMentorship, isTrue);
    expect(oneWayMentorship.isTwoWaySwap, isFalse);
    expect(oneWayMentorship.canUserTeachInSwap('learner1'), isFalse);
    expect(oneWayMentorship.canUserLearnInSwap('learner1'), isTrue);
    expect(oneWayMentorship.canUserTeachInSwap('teacher1'), isTrue);
    expect(oneWayMentorship.canUserLearnInSwap('teacher1'), isFalse);
    expect(oneWayMentorship.displayTeachLabel('learner1'), 'Learner Only');
  });

  testWidgets('SwapRequestDialog and ScheduleSessionSheet work for Learner <-> Both role pair',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final learnerOnly = UserModel(
      uid: 'learner1',
      fullName: 'Liam',
      email: 'liam@example.com',
      authProvider: 'email',
      roles: const [UserRoles.learner],
      activeRole: UserRoles.learner,
      learningSkills: [
        const SkillModel(
          id: 'l1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Beginner',
        ).toMap(),
      ],
    );
    final dualPartner = UserModel(
      uid: 'dual1',
      fullName: 'Sophia',
      email: 'sophia@example.com',
      authProvider: 'email',
      roles: const [UserRoles.teacher, UserRoles.learner],
      activeRole: UserRoles.both,
      teachingSkills: [
        const SkillModel(
          id: 't1',
          name: 'UI/UX Design',
          category: 'Design',
          experience: 'Advanced',
        ).toMap(),
      ],
      learningSkills: [
        const SkillModel(
          id: 'l2',
          name: 'Python',
          category: 'Programming',
          experience: 'Beginner',
        ).toMap(),
      ],
    );
    final match = SmartMatchingEngine.evaluatePair(
      currentUser: learnerOnly,
      partner: dualPartner,
    );

    SwapRequestDraft? draft;
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  draft = await showSwapRequestDialog(
                    context,
                    currentUser: learnerOnly,
                    match: match,
                  );
                },
                child: const Text('Request Mentorship'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Request Mentorship'));
    await tester.pumpAndSettle();

    expect(find.text('Learner Only'), findsOneWidget);
    expect(find.text('UI/UX Design'), findsWidgets);

    await tester.tap(find.text('Send Request'));
    await tester.pumpAndSettle();

    expect(draft, isNotNull);
    expect(draft!.skillYouOffer, '');
    expect(draft!.skillYouWant, 'UI/UX Design');

    // Teacher Sophia schedules the session and sets the Google Meet link
    final swap = SwapModel(
      id: 'swap-l-b',
      requesterUid: 'learner1',
      recipientUid: 'dual1',
      participants: const ['learner1', 'dual1'],
      requesterName: 'Liam',
      recipientName: 'Sophia',
      requesterOffersSkill: draft!.skillYouOffer,
      recipientOffersSkill: draft!.skillYouWant,
      matchScore: 80,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.accepted,
    );

    // Learner Liam has no schedulable swaps (only teacher can schedule)
    final learnerSessionsController = SessionsController(autoLoad: false);
    learnerSessionsController.currentUser.value = learnerOnly;
    learnerSessionsController.userSwaps.assignAll([swap]);
    expect(learnerSessionsController.schedulableSwaps, isEmpty);

    // Teacher Sophia can schedule the accepted swap
    final teacherSessionsController = SessionsController(autoLoad: false);
    teacherSessionsController.currentUser.value = dualPartner;
    teacherSessionsController.userSwaps.assignAll([swap]);
    expect(teacherSessionsController.schedulableSwaps.length, 1);

    ScheduleSessionResult? sessionDraft;
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  sessionDraft = await showScheduleSessionSheet(
                    context,
                    myUid: 'dual1',
                    availableSwaps: [swap],
                    existingSessions: const [],
                    initialSwap: swap,
                  );
                },
                child: const Text('Schedule As Teacher'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Schedule As Teacher'));
    await tester.pumpAndSettle();

    expect(
      find.text('Teacher: Sophia · Learner: Liam · Skill: UI/UX Design'),
      findsOneWidget,
    );

    final confirmBtn = find.text('Confirm Session Schedule');
    await tester.ensureVisible(confirmBtn);
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(sessionDraft, isNotNull);
    expect(sessionDraft!.teacherUid, 'dual1');
    expect(sessionDraft!.learnerUid, 'learner1');
    expect(sessionDraft!.skillName, 'UI/UX Design');

    // Verify Learner sees Message Teacher to Reschedule (no Reschedule / Start Session)
    final bookedSession = SessionModel(
      id: 'sess-role-1',
      swapId: 'swap-l-b',
      participants: const ['dual1', 'learner1'],
      teacherUid: 'dual1',
      teacherName: 'Sophia',
      learnerUid: 'learner1',
      learnerName: 'Liam',
      skillName: 'UI/UX Design',
      durationMinutes: 60,
      startTime: DateTime(2026, 12, 30, 17, 0),
      endTime: DateTime(2026, 12, 30, 18, 0),
      mode: SessionMeetingMode.online,
      meetingLink: 'https://meet.google.com/abc-defg-hij',
      status: SessionStatus.scheduled,
    );
    learnerSessionsController.selectDate(DateTime(2026, 12, 30));
    learnerSessionsController.allSessions.assignAll([bookedSession]);
    Get.delete<SessionsController>(force: true);
    Get.put<SessionsController>(learnerSessionsController);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const SessionsView(),
      ),
    );
    await tester.pumpAndSettle();

    final msgTeacherFinder = find.text('Message Teacher to Reschedule');
    await tester.ensureVisible(msgTeacherFinder);
    expect(msgTeacherFinder, findsOneWidget);
    expect(find.text('Reschedule'), findsNothing);
    expect(find.text('Start Session'), findsNothing);
  });

  testWidgets('SwapsView shows Message Teacher draft flows and ChatRoomController prefills input box',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final learnerOnly = UserModel(
      uid: 'learner1',
      fullName: 'Liam',
      email: 'liam@example.com',
      authProvider: 'email',
      roles: const [UserRoles.learner],
      activeRole: UserRoles.learner,
    );

    const acceptedMentorship = SwapModel(
      id: 'swap-sched-msg-1',
      requesterUid: 'learner1',
      recipientUid: 'dual1',
      participants: ['learner1', 'dual1'],
      requesterName: 'Liam',
      recipientName: 'Sophia',
      requesterOffersSkill: '',
      recipientOffersSkill: 'UI/UX Design',
      matchScore: 88,
      sessionDuration: '2 hours',
      sessionMode: 'Online',
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.accepted,
    );

    final scheduledMentorship = SwapModel(
      id: 'swap-sched-msg-2',
      requesterUid: 'learner1',
      recipientUid: 'dual2',
      participants: const ['learner1', 'dual2'],
      requesterName: 'Liam',
      recipientName: 'Apurv',
      requesterOffersSkill: '',
      recipientOffersSkill: 'Flutter',
      matchScore: 95,
      sessionDuration: '1 hour',
      sessionMode: 'Online',
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.scheduled,
      scheduledAt: DateTime(2026, 12, 30, 17, 0),
    );

    final scheduleDraft = acceptedMentorship.scheduleRequestDraftMessage('learner1');
    expect(scheduleDraft, contains('Sophia'));
    expect(scheduleDraft, contains('UI/UX Design'));
    expect(scheduleDraft, contains('schedule'));

    final rescheduleDraft =
        scheduledMentorship.scheduleRequestDraftMessage('learner1');
    expect(rescheduleDraft, contains('Apurv'));
    expect(rescheduleDraft, contains('Flutter'));
    expect(rescheduleDraft, contains('reschedule'));
    expect(rescheduleDraft, contains('30/12/2026'));

    final swapsController = SwapsController(autoLoad: false);
    swapsController.currentUser.value = learnerOnly;
    swapsController.allSwaps.assignAll([acceptedMentorship, scheduledMentorship]);
    Get.delete<SwapsController>(force: true);
    Get.put<SwapsController>(swapsController);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const SwapsView(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Message Teacher to Schedule'), findsOneWidget);
    expect(find.text('Message Teacher to Reschedule'), findsOneWidget);
    expect(find.text('Schedule'), findsNothing);
    expect(find.text('Start Session'), findsNothing);

    // Verify ChatRoomView pre-fills text input box with the passed initialDraft
    Get.delete<ChatRoomController>(force: true);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                Get.to<void>(
                  () => const ChatRoomView(),
                  binding: BindingsBuilder(() {
                    Get.put<ChatRoomController>(
                      ChatRoomController(autoLoad: false),
                    );
                  }),
                  arguments: {'initialDraft': scheduleDraft},
                );
              },
              child: const Text('Open Draft Chat'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Draft Chat'));
    await tester.pumpAndSettle();

    final loadedRoomController = Get.find<ChatRoomController>();
    expect(loadedRoomController.textController.text, scheduleDraft);
    expect(find.text(scheduleDraft), findsOneWidget);
  });

  testWidgets(
      'Responsive helpers and views render cleanly across compact, landscape, and tablet sizes',
      (WidgetTester tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    tester.view.devicePixelRatio = 1.0;

    final now = DateTime.now();
    final sampleSwap = SwapModel(
      id: 'resp_swap_1',
      requesterUid: 'teacher1',
      recipientUid: 'learner1',
      participants: const ['teacher1', 'learner1'],
      requesterName: 'Apurv',
      recipientName: 'Sophia',
      requesterOffersSkill: 'Flutter',
      recipientOffersSkill: 'UI/UX',
      matchScore: 94.0,
      requesterAccepted: true,
      recipientAccepted: true,
      status: SwapStatus.scheduled,
      scheduledAt: now.add(const Duration(days: 1)),
    );

    final swapsController = SwapsController(autoLoad: false)
      ..currentUser.value = UserModel(
        uid: 'teacher1',
        fullName: 'Apurv',
        email: 'apurv@test.com',
        authProvider: 'email',
        roles: const ['teacher', 'learner'],
        activeRole: 'both',
      )
      ..allSwaps.assignAll([sampleSwap]);
    Get.delete<SwapsController>(force: true);
    Get.put<SwapsController>(swapsController);

    final sessionsController = SessionsController(autoLoad: false)
      ..currentUser.value = swapsController.currentUser.value
      ..userSwaps.assignAll([sampleSwap])
      ..allSessions.assignAll([
        SessionModel(
          id: 'resp_sess_1',
          swapId: 'resp_swap_1',
          participants: const ['teacher1', 'learner1'],
          teacherUid: 'teacher1',
          teacherName: 'Apurv',
          learnerUid: 'learner1',
          learnerName: 'Sophia',
          skillName: 'Flutter',
          durationMinutes: 60,
          startTime: now.add(const Duration(days: 1)),
          endTime: now.add(const Duration(days: 1, hours: 1)),
          mode: SessionMeetingMode.online,
          meetingLink: 'https://meet.google.com/abc-defg-hij',
        ),
      ]);
    Get.delete<SessionsController>(force: true);
    Get.put<SessionsController>(sessionsController);

    final sizes = <Size>[
      const Size(320, 568), // compact portrait phone
      const Size(780, 360), // landscape phone
      const Size(1080, 800), // wide tablet / desktop
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;

      // 1. AuthScaffold + ResponsiveSummaryStrip + ResponsiveCardGrid
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.25),
            ),
            child: Builder(
              builder: (context) {
                final sheetH = ResponsiveBreakpoints.adaptiveSheetHeight(
                  context,
                  ratio: 0.9,
                  maxHeight: 800,
                );
                expect(sheetH, lessThanOrEqualTo(size.height));
                return AuthScaffold(
                  headerSubtitle: 'Welcome',
                  headerTitle: 'Log in',
                  cardSubtitle: 'Responsive Check',
                  child: Column(
                    children: [
                      ResponsiveSummaryStrip(
                        children: List.generate(
                          4,
                          (i) => Container(
                            padding: const EdgeInsets.all(8),
                            color: AppColors.softIvory,
                            child: Text('Stat $i'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ResponsiveCardGrid(
                        children: List.generate(
                          2,
                          (i) => Container(
                            padding: const EdgeInsets.all(12),
                            color: AppColors.paleLavender,
                            child: Text('Card $i'),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. SwapsView across compact, landscape, and wide screens
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: const SwapsView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 3. SessionsView across compact, landscape (side-by-side calendar on wide), and wide screens
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: const SessionsView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 4. SplashView stays vertically centered (not pinned to top)
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashView(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final titleCenterY = tester.getCenter(find.text('Swapistry')).dy;
      expect(titleCenterY, greaterThan(size.height * 0.3));
      expect(titleCenterY, lessThan(size.height * 0.7));

      // 5. IntroView fits viewport without vertical scroll and paginates cleanly across compact, landscape, and wide screens
      Get.delete<IntroController>(force: true);
      Get.put(IntroController());
      await tester.pumpWidget(
        const GetMaterialApp(
          home: IntroView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('SHARE YOUR CRAFT'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(IntroView),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('SMART ROLE MATCHING'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('FAIR CREDIT ECONOMY'), findsOneWidget);
    }
  });

  testWidgets('AuthScaffold login layout adapts cleanly to portrait and wide screens', (
    tester,
  ) async {
    const loginSizes = <Size>[
      Size(320, 568),
      Size(390, 844),
      Size(780, 360),
      Size(1080, 800),
    ];

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    tester.view.devicePixelRatio = 1.0;

    for (final size in loginSizes) {
      tester.view.physicalSize = size;
      final emailCtrl = TextEditingController();
      final passCtrl = TextEditingController();

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.2),
            ),
            child: AuthScaffold(
              headerSubtitle: '',
              headerTitle: 'Sign into your account',
              cardSubtitle: 'New skill swaps personalized for you are waiting.',
              footer: AuthFooterPrompt(
                prompt: "Don't have an account? ",
                actionText: 'Sign up',
                onTap: () {},
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthTextField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: emailCtrl,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: passCtrl,
                    obscureText: true,
                  ),
                  const SizedBox(height: 20),
                  AuthPrimaryButton(
                    label: 'Sign in',
                    isLoading: false,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 18),
                  AuthSocialSection(
                    googleLabel: 'Continue with Google',
                    onGooglePressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Swapistry'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Sign into your account'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('or'), findsOneWidget);
      expect(find.byType(Divider), findsNWidgets(2));
      expect(
        (tester.getCenter(find.text('or')).dx - size.width / 2).abs(),
        lessThan(2.0),
      );
      expect(find.text('Continue with Google'), findsOneWidget);

      // Verify Register inner-screen header + back button + 4 fields
      final nameCtrl = TextEditingController();
      final confirmCtrl = TextEditingController();
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.2),
            ),
            child: AuthScaffold(
              headerSubtitle: '',
              headerTitle: 'Create your account',
              cardSubtitle: 'Start swapping skills and booking sessions today.',
              showBackButton: true,
              footer: AuthFooterPrompt(
                prompt: 'Already have an account? ',
                actionText: 'Sign in',
                onTap: () {},
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthTextField(
                    label: 'Full name',
                    hint: 'Enter your full name',
                    controller: nameCtrl,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: emailCtrl,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: passCtrl,
                    obscureText: true,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    label: 'Confirm password',
                    hint: 'Re-type your password',
                    controller: confirmCtrl,
                    obscureText: true,
                  ),
                  const SizedBox(height: 22),
                  AuthPrimaryButton(
                    label: 'Create account',
                    isLoading: false,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 22),
                  AuthSocialSection(
                    googleLabel: 'Continue with Google',
                    onGooglePressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('or'), findsOneWidget);

      // Verify Forgot Password screen with overlapping emblem & reset CTA
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.2),
            ),
            child: AuthScaffold(
              headerSubtitle: '',
              headerTitle: 'Reset your password',
              cardSubtitle: 'Enter the email address you used to register with.',
              showBackButton: true,
              footer: AuthFooterPrompt(
                prompt: "Don't have an account? ",
                actionText: 'Sign up',
                onTap: () {},
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthTextField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: emailCtrl,
                  ),
                  const SizedBox(height: 18),
                  AuthPrimaryButton(
                    label: 'Send reset link',
                    isLoading: false,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Reset your password'), findsOneWidget);
      expect(find.text('Send reset link'), findsOneWidget);

      nameCtrl.dispose();
      confirmCtrl.dispose();
      emailCtrl.dispose();
      passCtrl.dispose();
    }
  });
}
