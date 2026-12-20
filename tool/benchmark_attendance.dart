import 'package:attendly/features/attendance/domain/entities/attendance_calculation_method.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_session.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendly/features/attendance/domain/entities/insights_filter.dart';
import 'package:attendly/features/attendance/domain/entities/session_component.dart';
import 'package:attendly/features/attendance/domain/services/attendance_calculator.dart';
import 'package:attendly/features/semesters/domain/entities/semester.dart';
import 'package:attendly/features/subjects/domain/entities/subject.dart';

// Run as a native executable with `dart compile exe tool/benchmark_attendance.dart`.
// Fixture construction and the dashboard's existing summary are outside the timer.
void main() {
  final today = DateTime(2026, 11, 15);
  final semester = Semester(
    id: 1,
    name: 'Benchmark semester',
    calculationMethod: AttendanceCalculationMethod.componentAverage,
    createdAt: today,
    updatedAt: today,
  );
  final subjects = List.generate(
    6,
    (index) => Subject(
      id: index + 1,
      semesterId: semester.id,
      name: 'Subject ${index + 1}',
      labEnabled: true,
      createdAt: today,
      updatedAt: today,
    ),
  );
  const calculator = AttendanceCalculator();
  const filter = InsightsFilter(dateRangeType: DateRangeType.last7Days);
  final week = List.generate(
    7,
    (index) => _dateKey(DateTime(today.year, today.month, today.day - index)),
  );

  for (final (days, sessionsPerDay) in [(120, 6), (150, 20)]) {
    final sessions = <AttendanceSession>[];
    for (var offset = 0; offset < days; offset++) {
      final date = DateTime(today.year, today.month, today.day - offset);
      final dateKey = _dateKey(date);
      for (var slot = 0; slot < sessionsPerDay; slot++) {
        sessions.add(
          AttendanceSession(
            id: sessions.length + 1,
            subjectId: subjects[slot % subjects.length].id,
            sessionDate: dateKey,
            component: SessionComponent.values[(offset + slot) % 2],
            status: slot == 0
                ? AttendanceStatus.absent
                : AttendanceStatus.present,
            createdAt: date,
            updatedAt: date,
          ),
        );
      }
    }

    final summary = calculator.calculateSemester(
      semester: semester,
      subjects: subjects,
      sessions: sessions,
    );

    int scanWeek() {
      var flags = 0;
      for (final date in week) {
        final day = sessions.where((s) => s.sessionDate == date).toList();
        flags = _appendFlags(
          flags,
          day.any((s) => s.isPresent),
          day.any((s) => s.isAbsent),
        );
      }
      return flags;
    }

    int lookUpWeek() {
      var flags = 0;
      for (final date in week) {
        final point = summary.trendPointForDate(date);
        flags = _appendFlags(
          flags,
          point != null && point.presentOnDate > 0,
          point != null && point.conductedOnDate > point.presentOnDate,
        );
      }
      return flags;
    }

    List<AttendanceSession> scanDates() => _scanLastSevenDays(sessions, today);
    List<AttendanceSession> filterDates() =>
        filter.filterSessions(sessions, now: today);

    int summarize(List<AttendanceSession> filtered) => calculator
        .calculateSemester(
          semester: semester,
          subjects: subjects,
          sessions: filtered,
        )
        .totalPresent;

    final expectedDates = scanDates();
    final actualDates = filterDates();
    if (scanWeek() != lookUpWeek() ||
        actualDates.length != expectedDates.length ||
        actualDates.indexed.any(
          (entry) => entry.$2 != expectedDates[entry.$1],
        )) {
      throw StateError('Unexpected benchmark fixture result.');
    }

    print('\n${sessions.length} sessions across $days days');
    _compare('Dashboard week indicators', scanWeek, lookUpWeek);
    _compare(
      'Insights last-7-days filter',
      () => scanDates().length,
      () => filterDates().length,
    );
    _compare(
      'Insights last-7-days filter and summary',
      () => summarize(scanDates()),
      () => summarize(filterDates()),
    );
  }
}

String _dateKey(DateTime date) => date.toIso8601String().substring(0, 10);

int _appendFlags(int flags, bool present, bool absent) =>
    (flags << 2) | (present ? 1 : 0) | (absent ? 2 : 0);

// The previous implementation parsed each session date and calculated the
// range boundaries again for each session passing the subject/component checks.
List<AttendanceSession> _scanLastSevenDays(
  List<AttendanceSession> sessions,
  DateTime now,
) => sessions.where((session) {
  final parts = session.sessionDate.split('-');
  final date = DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
  final today = DateTime(now.year, now.month, now.day);
  final sevenDaysAgo = today.subtract(const Duration(days: 6));
  return !date.isBefore(sevenDaysAgo) && !date.isAfter(today);
}).toList();

void _compare(String label, int Function() before, int Function() after) {
  var checksum = 0;
  final operations = [before, after];
  final samples = [<double>[], <double>[]];
  // Warm up both paths, then alternate their order across seven samples.
  for (var sample = 0; sample < 8; sample++) {
    for (var offset = 0; offset < operations.length; offset++) {
      final index = (sample + offset) % operations.length;
      final operation = operations[index];
      final timer = Stopwatch()..start();
      var iterations = 0;
      do {
        checksum += operation();
        iterations++;
      } while (timer.elapsedMilliseconds < 100);
      if (sample > 0) {
        samples[index].add(timer.elapsedMicroseconds / iterations);
      }
    }
  }
  for (final timings in samples) {
    timings.sort();
  }
  final oldMedian = samples[0][samples[0].length ~/ 2];
  final newMedian = samples[1][samples[1].length ~/ 2];
  final speedup = oldMedian / newMedian;
  print(
    '$label: ${oldMedian.toStringAsFixed(3)} → '
    '${newMedian.toStringAsFixed(3)} µs/op '
    '(${speedup.toStringAsFixed(1)}x, checksum $checksum)',
  );
}
