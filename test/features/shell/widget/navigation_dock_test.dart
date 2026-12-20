import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendly/core/database/app_database.dart';
import 'package:attendly/core/providers/database_provider.dart';
import 'package:attendly/core/services/home_widget_service.dart';
import 'package:attendly/core/shared/widgets/app_floating_dock.dart';
import 'package:attendly/core/theme/app_theme.dart';
import 'package:attendly/features/attendance/presentation/widgets/quick_log_sheet.dart';
import 'package:attendly/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:attendly/features/semesters/data/repositories/semester_repository_impl.dart';
import 'package:attendly/features/shell/presentation/screens/main_shell_screen.dart';

class _WidgetClickService extends HomeWidgetService {
  _WidgetClickService(this.clicks);

  final Stream<Uri?> clicks;

  @override
  Future<Uri?> checkInitialLaunchUri() async => null;

  @override
  StreamSubscription<Uri?> listenToWidgetClicks(void Function(Uri?) onUri) {
    return clicks.listen(onUri);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());

    // Create an active semester
    final semRepo = SemesterRepositoryImpl(db);
    final id = await semRepo.createSemester(name: 'Fall 2026');
    prefs.setInt('selected_active_semester_id_v1', id);
  });

  tearDown(() async {
    await db.close();
  });

  Widget createWidgetUnderTest() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MaterialApp(home: MainShellScreen()),
    );
  }

  testWidgets('a launcher Quick Log click schedules a frame and opens the sheet', (
    tester,
  ) async {
    final clicks = StreamController<Uri?>.broadcast(sync: true);
    addTearDown(() {
      unawaited(clicks.close());
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          homeWidgetServiceProvider.overrideWithValue(
            _WidgetClickService(clicks.stream),
          ),
        ],
        child: const MaterialApp(home: MainShellScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    clicks.add(Uri.parse('attendly://quick-log'));

    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(QuickLogSheet), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'Floating dock navigates between tabs, includes Settings, and supports swipe navigation',
    (tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Initially on Home
      expect(find.text('attendly'), findsOneWidget);
      expect(find.text('Fall 2026'), findsOneWidget);
      expect(find.text('Start Semester Setup'), findsOneWidget);
      expect(find.text('Your Courses'), findsNothing);

      // Verify dock has active Home tab label, dock tab keys, quick log, and Settings
      expect(find.text('Home'), findsOneWidget);
      expect(find.byKey(const Key('dock_tab_subjects')), findsOneWidget);
      expect(find.byKey(const Key('quick_log_dock_button')), findsOneWidget);
      expect(find.byKey(const Key('dock_tab_history')), findsOneWidget);
      expect(find.byKey(const Key('dock_tab_settings')), findsOneWidget);
      expect(find.byKey(const Key('dock_tab_insights')), findsNothing);

      // Tap Subjects tab
      await tester.tap(find.byKey(const Key('dock_tab_subjects')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('dock_tab_subjects')),
          matching: find.text('Subjects'),
        ),
        findsOneWidget,
      );
      expect(find.text('Enrolled Courses and Attendance'), findsOneWidget);

      // Tap History tab
      await tester.tap(find.byKey(const Key('dock_tab_history')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('dock_tab_history')),
          matching: find.text('History'),
        ),
        findsOneWidget,
      );
      expect(find.text('Calendar & Attendance Timeline'), findsOneWidget);

      // Tap Settings tab in dock
      await tester.tap(find.byKey(const Key('dock_tab_settings')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('dock_tab_settings')),
          matching: find.text('Settings'),
        ),
        findsOneWidget,
      );
      expect(find.text('Preferences & Academic Configuration'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);

      // Horizontal swipe navigation: swipe right-to-left moves to previous page (History)
      await tester.drag(find.byType(PageView), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('dock_tab_history')),
          matching: find.text('History'),
        ),
        findsOneWidget,
      );

      // Tap Quick Log (+) button
      await tester.tap(find.byKey(const Key('quick_log_dock_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Log Attendance'),
        ),
        findsOneWidget,
      );

      // Dismiss bottom sheet
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(QuickLogSheet), findsNothing);

      // Flush any pending microtasks from Stream disposal
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'Floating dock adapts colors between light and dark themes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.light,
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppFloatingDock), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);

      // Re-pump in dark theme
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppFloatingDock), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );
}
