import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendly/core/database/app_database.dart';
import 'package:attendly/core/providers/database_provider.dart';
import 'package:attendly/core/services/notification_service.dart';
import 'package:attendly/core/shared/widgets/app_button.dart';
import 'package:attendly/core/shared/widgets/apple/apple_list_tile.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_theme.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_calculation_method.dart';
import 'package:attendly/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:attendly/features/semesters/data/repositories/semester_repository_impl.dart';
import 'package:attendly/features/semesters/presentation/screens/semester_setup_screen.dart';

class _FakeNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleDailyAttendanceReminder({
    required int hour,
    required int minute,
    String? title,
    String? body,
  }) async {}

  @override
  Future<void> cancelDailyAttendanceReminder() async {}

  @override
  Future<void> showTestNotification({String? title, String? body}) async {}

  @override
  Future<bool> areNotificationsEnabled() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Widget createWidgetUnderTest({ThemeData? theme}) {
    final router = GoRouter(
      initialLocation: '/setup',
      routes: [
        GoRoute(path: '/setup', builder: (_, _) => const SemesterSetupScreen()),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Home Screen')),
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(
          _FakeNotificationService(),
        ),
      ],
      child: MaterialApp.router(routerConfig: router, theme: theme),
    );
  }

  testWidgets('SemesterSetupScreen shows validation error when name is empty', (
    tester,
  ) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Set Up First Semester'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);

    // Tap Save & Continue with blank field
    await tester.ensureVisible(find.text('Save & Continue'));
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a semester name.'), findsOneWidget);
  });

  testWidgets(
    'SemesterSetupScreen shows both formulas and saves 50/50 by default',
    (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('(Lecture % + Lab %) / 2'), findsOneWidget);
      expect(
        find.text('(Total Attended / Total Conducted) × 100'),
        findsOneWidget,
      );

      // Enter name
      await tester.enterText(find.byType(TextFormField), 'Semester 3');
      await tester.pumpAndSettle();

      // Tap Save & Continue
      await tester.ensureVisible(find.text('Save & Continue'));
      await tester.tap(find.text('Save & Continue'));
      await tester.pumpAndSettle();

      // Check database has record
      final repo = SemesterRepositoryImpl(db);
      final semesters = await repo.getSemesters();
      expect(semesters.length, equals(1));
      expect(semesters.first.name, equals('Semester 3'));
      expect(semesters.first.attendanceThreshold, equals(0.75));
      expect(
        semesters.first.calculationMethod,
        AttendanceCalculationMethod.componentAverage,
      );
    },
  );

  testWidgets('SemesterSetupScreen can select Equal weight', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    final equalWeight = find.text('Equal weight');
    await tester.ensureVisible(equalWeight);
    await tester.tap(equalWeight);
    await tester.pumpAndSettle();

    final group = tester.widget<RadioGroup<AttendanceCalculationMethod>>(
      find.byType(RadioGroup<AttendanceCalculationMethod>),
    );
    expect(group.groupValue, AttendanceCalculationMethod.rawCombined);
  });

  testWidgets('renders Scan QR to Import Semester button', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(AppButton, 'Scan QR to Import Semester'),
      findsOneWidget,
    );
  });

  testWidgets('reminder shows a white switch thumb and a Settings icon tile', (
    tester,
  ) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(createWidgetUnderTest(theme: theme));
      await tester.pumpAndSettle();

      final switchFinder = find.byType(Switch);
      final reminderSwitch = tester.widget<Switch>(switchFinder);
      expect(reminderSwitch.value, isTrue);
      expect(reminderSwitch.activeThumbColor, Colors.white);
      expect(reminderSwitch.activeTrackColor, theme.colorScheme.primary);

      final tile = tester.widget<AppleIconTile>(find.byType(AppleIconTile));
      expect(tile.icon, AppIcons.notification);
      expect(tile.iconColor, Colors.white);
      expect(tile.backgroundColor, theme.colorScheme.primary);

      await tester.ensureVisible(switchFinder);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      expect(find.text('Preferred Reminder Time'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    }
  });
}
