import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:attendly/features/attendance/domain/entities/semester_attendance_summary.dart';
import 'package:attendly/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:attendly/features/semesters/presentation/providers/semesters_provider.dart';

enum DashboardAttendanceScope { overall, monthly }

class DashboardAttendanceScopeNotifier
    extends Notifier<DashboardAttendanceScope> {
  @override
  DashboardAttendanceScope build() => DashboardAttendanceScope.overall;

  void setScope(DashboardAttendanceScope scope) => state = scope;
}

final dashboardAttendanceScopeProvider =
    NotifierProvider<
      DashboardAttendanceScopeNotifier,
      DashboardAttendanceScope
    >(DashboardAttendanceScopeNotifier.new);

class SelectedDashboardMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    // Reset to the current month whenever the active semester changes.
    ref.watch(activeSemesterProvider.select((s) => s?.id));
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final candidate = DateTime(state.year, state.month + 1, 1);
    if (!candidate.isAfter(currentMonth)) {
      state = candidate;
    }
  }

  void setMonth(DateTime month) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final normalized = DateTime(month.year, month.month, 1);
    state = normalized.isAfter(currentMonth) ? currentMonth : normalized;
  }

  void resetToCurrentMonth() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month, 1);
  }
}

final selectedDashboardMonthProvider =
    NotifierProvider<SelectedDashboardMonthNotifier, DateTime>(
      SelectedDashboardMonthNotifier.new,
    );

final activeDashboardAttendanceSummaryProvider =
    Provider<AsyncValue<SemesterAttendanceSummary?>>((ref) {
      final scope = ref.watch(dashboardAttendanceScopeProvider);
      switch (scope) {
        case DashboardAttendanceScope.overall:
          return ref.watch(semesterAttendanceSummaryProvider);
        case DashboardAttendanceScope.monthly:
          final selectedMonth = ref.watch(selectedDashboardMonthProvider);
          return ref.watch(attendanceSummaryForMonthProvider(selectedMonth));
      }
    });
