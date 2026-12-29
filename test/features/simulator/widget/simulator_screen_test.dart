import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendly/core/database/app_database.dart';
import 'package:attendly/core/providers/database_provider.dart';
import 'package:attendly/core/theme/app_theme.dart';
import 'package:attendly/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendly/features/attendance/domain/entities/session_component.dart';
import 'package:attendly/features/attendance/presentation/widgets/attendance_action_button.dart';
import 'package:attendly/features/onboarding/presentation/providers/onboarding_provider.dart';
import 'package:attendly/features/semesters/data/repositories/semester_repository_impl.dart';
import 'package:attendly/features/simulator/presentation/screens/simulator_screen.dart';
import 'package:attendly/features/subjects/data/repositories/subject_repository_impl.dart';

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

  Future<({int semId, int subId})> seedNetworksSemester({
    bool addSecondSubject = false,
  }) async {
    final semRepo = SemesterRepositoryImpl(db);
    final semId = await semRepo.createSemester(
      name: 'Fall 2026',
      attendanceThreshold: 0.75,
    );
    prefs.setInt('selected_active_semester_id_v1', semId);

    final subRepo = SubjectRepositoryImpl(db);
    final subId = await subRepo.createSubject(
      semesterId: semId,
      name: 'Networks',
      lectureEnabled: true,
      labEnabled: true,
    );
    if (addSecondSubject) {
      await subRepo.createSubject(
        semesterId: semId,
        name: 'Algorithms',
        lectureEnabled: true,
        labEnabled: false,
      );
    }

    final attRepo = AttendanceRepositoryImpl(db);
    // Actual baseline: 8 Present, 2 Absent = 80%
    for (var i = 1; i <= 8; i++) {
      await attRepo.createSession(
        subjectId: subId,
        sessionDate: '2026-11-${i.toString().padLeft(2, '0')}',
        component: SessionComponent.lecture,
        status: AttendanceStatus.present,
      );
    }
    for (var i = 1; i <= 2; i++) {
      await attRepo.createSession(
        subjectId: subId,
        sessionDate: '2026-11-${(i + 8).toString().padLeft(2, '0')}',
        component: SessionComponent.lecture,
        status: AttendanceStatus.absent,
      );
    }

    return (semId: semId, subId: subId);
  }

  Widget createWidgetUnderTest({ThemeData? theme}) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: const SimulatorScreen(),
      ),
    );
  }

  group('SimulatorScreen Widget Tests', () {
    testWidgets(
      'renders distinct What-If Mode UI with horizontal meter card, quick scenarios, and native AttendanceActionButtons',
      (tester) async {
        await seedNetworksSemester();

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        expect(find.text('What-If Mode'), findsOneWidget);
        expect(find.text('Attendance Simulator'), findsOneWidget);
        expect(
          find.text('Fall 2026 · Preview only, nothing is saved'),
          findsOneWidget,
        );
        expect(find.text('BASELINE ATTENDANCE'), findsOneWidget);
        expect(find.text('On Target'), findsOneWidget);
        expect(find.text('Attend 1 each'), findsOneWidget);
        expect(find.text('Miss 1 each'), findsOneWidget);
        expect(find.text('Simulate Classes'), findsOneWidget);
        expect(find.text('Tap to preview'), findsOneWidget);
        expect(find.text('Networks'), findsOneWidget);
        expect(find.byType(AttendanceActionButton), findsNWidgets(4));
        expect(find.text('Reset'), findsNothing);
        // No circular donut gauge clone from Home
        expect(find.byType(CustomPaint), findsWidgets);
        expect(find.text('Current Attendance'), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      'tapping Present increments counter, updates horizontal meter to PROJECTED ATTENDANCE, and shows sticky bar',
      (tester) async {
        final ids = await seedNetworksSemester();

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        final lectureBlock = find.byKey(
          ValueKey('${ids.subId}_${SessionComponent.lecture.name}'),
        );
        final presentBtn = find.descendant(
          of: lectureBlock,
          matching: find.text('Present'),
        );
        await tester.ensureVisible(presentBtn);
        await tester.pumpAndSettle();
        await tester.tap(presentBtn);
        await tester.pumpAndSettle();

        expect(find.text('PROJECTED ATTENDANCE'), findsOneWidget);
        expect(find.text('from 80%'), findsOneWidget);
        expect(
          find.descendant(
            of: lectureBlock,
            matching: find.text('Present · 1'),
          ),
          findsOneWidget,
        );
        // 9/11 = 81.8%
        expect(find.text('81.8%'), findsWidgets);
        expect(find.text('+1.8%'), findsWidgets);
        expect(find.text('1 simulated'), findsOneWidget);
        expect(find.text('Projected 81.8%'), findsOneWidget);
        expect(find.text('1 simulated · 1 P · 0 A'), findsOneWidget);
        expect(find.text('Reset'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      '1-tap quick scenarios (Attend 1 each & Miss 1 each) simulate across all subjects',
      (tester) async {
        await seedNetworksSemester(addSecondSubject: true);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Attend 1 each'));
        await tester.pumpAndSettle();

        // 2 subjects => 2 simulated present sessions (9/11 + 1/1 = 10/12 = 83.3%)
        expect(find.text('2 simulated'), findsOneWidget);
        expect(find.text('2 simulated · 2 P · 0 A'), findsOneWidget);
        expect(find.text('83.3%'), findsWidgets);

        await tester.tap(find.text('Miss 1 each'));
        await tester.pumpAndSettle();

        // Now 4 simulated sessions (2 P, 2 A) => 10/14 = 71.4% (< 75% target)
        expect(find.text('4 simulated'), findsOneWidget);
        expect(find.text('4 simulated · 2 P · 2 A'), findsOneWidget);
        expect(find.text('71.4%'), findsWidgets);
        expect(find.text('Drops below your 75% target'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      'tapping built-in decrement stepper restores idle button and baseline',
      (tester) async {
        final ids = await seedNetworksSemester();

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        final lectureBlock = find.byKey(
          ValueKey('${ids.subId}_${SessionComponent.lecture.name}'),
        );
        final presentBtn = find.descendant(
          of: lectureBlock,
          matching: find.text('Present'),
        );
        await tester.ensureVisible(presentBtn);
        await tester.pumpAndSettle();
        await tester.tap(presentBtn);
        await tester.pumpAndSettle();

        expect(find.text('Present · 1'), findsOneWidget);
        expect(find.text('Reset'), findsOneWidget);

        // Tap the built-in '-' decrement stepper on AttendanceActionButton
        await tester.tap(find.byTooltip('Remove 1 Present'));
        await tester.pumpAndSettle();

        expect(find.text('Present · 1'), findsNothing);
        expect(find.text('BASELINE ATTENDANCE'), findsOneWidget);
        expect(find.text('Tap to preview'), findsOneWidget);
        expect(find.text('Reset'), findsNothing);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      'tapping Absent multiple times lowers projection below target and Reset clears state',
      (tester) async {
        final ids = await seedNetworksSemester();

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        final lectureBlock = find.byKey(
          ValueKey('${ids.subId}_${SessionComponent.lecture.name}'),
        );
        final absentBtn = find.descendant(
          of: lectureBlock,
          matching: find.text('Absent'),
        );
        await tester.ensureVisible(absentBtn);
        await tester.pumpAndSettle();
        await tester.tap(absentBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: lectureBlock,
            matching: find.text('Absent · 1'),
          ),
        );
        await tester.pumpAndSettle();

        // 8/12 = 66.7% (< 75% target)
        expect(
          find.descendant(
            of: lectureBlock,
            matching: find.text('Absent · 2'),
          ),
          findsOneWidget,
        );
        expect(find.text('66.7%'), findsWidgets);
        expect(find.text('Drops below your 75% target'), findsOneWidget);
        expect(find.text('2 simulated · 0 P · 2 A'), findsOneWidget);

        await tester.tap(find.text('Reset'));
        await tester.pumpAndSettle();

        expect(find.text('Reset'), findsNothing);
        expect(find.text('Tap to preview'), findsOneWidget);
        expect(find.text('BASELINE ATTENDANCE'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );

    testWidgets(
      'renders cleanly in Dark Mode and narrow 320px width with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ids = await seedNetworksSemester();

        await tester.pumpWidget(
          createWidgetUnderTest(theme: AppTheme.darkTheme),
        );
        await tester.pumpAndSettle();

        final lectureBlock = find.byKey(
          ValueKey('${ids.subId}_${SessionComponent.lecture.name}'),
        );
        final presentBtn = find.descendant(
          of: lectureBlock,
          matching: find.text('Present'),
        );
        await tester.ensureVisible(presentBtn);
        await tester.pumpAndSettle();
        await tester.tap(presentBtn);
        await tester.pumpAndSettle();

        expect(find.text('Present · 1'), findsOneWidget);
        expect(find.text('Reset'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(Duration.zero);
      },
    );
  });
}
