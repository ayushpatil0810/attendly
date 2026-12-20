import 'attendance_session.dart';
import 'session_component.dart';

enum DateRangeType {
  allTime('All Time'),
  last7Days('Last 7 Days'),
  last30Days('Last 30 Days'),
  custom('Custom');

  const DateRangeType(this.label);
  final String label;
}

class InsightsFilter {
  const InsightsFilter({
    this.dateRangeType = DateRangeType.allTime,
    this.customStartDate,
    this.customEndDate,
    this.subjectId,
    this.component,
  });

  final DateRangeType dateRangeType;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final int? subjectId;
  final SessionComponent? component;

  bool get isDefault =>
      dateRangeType == DateRangeType.allTime &&
      subjectId == null &&
      component == null;

  InsightsFilter copyWith({
    DateRangeType? dateRangeType,
    DateTime? customStartDate,
    DateTime? customEndDate,
    int? Function()? subjectId,
    SessionComponent? Function()? component,
  }) {
    return InsightsFilter(
      dateRangeType: dateRangeType ?? this.dateRangeType,
      customStartDate: customStartDate ?? this.customStartDate,
      customEndDate: customEndDate ?? this.customEndDate,
      subjectId: subjectId != null ? subjectId() : this.subjectId,
      component: component != null ? component() : this.component,
    );
  }

  /// Determines whether a session satisfies this filter.
  bool matches(AttendanceSession session, {DateTime? now}) {
    if (!_matchesSubjectAndComponent(session)) return false;
    if (dateRangeType == DateRangeType.allTime) return true;
    final (start, end) = _dateBounds(now);
    return _dateMatches(session.sessionDate, start, end);
  }

  /// Filters a list of attendance sessions according to this filter.
  List<AttendanceSession> filterSessions(
    List<AttendanceSession> sessions, {
    DateTime? now,
  }) {
    if (isDefault) return sessions;
    if (dateRangeType == DateRangeType.allTime) {
      return sessions.where(_matchesSubjectAndComponent).toList();
    }

    final (start, end) = _dateBounds(now);
    final matchesByDate = <String, bool>{};
    return [
      for (final session in sessions)
        if (_matchesSubjectAndComponent(session) &&
            (matchesByDate[session.sessionDate] ??= _dateMatches(
              session.sessionDate,
              start,
              end,
            )))
          session,
    ];
  }

  bool _matchesSubjectAndComponent(AttendanceSession session) =>
      (subjectId == null || session.subjectId == subjectId) &&
      (component == null || session.component == component);

  (DateTime?, DateTime?) _dateBounds(DateTime? now) {
    switch (dateRangeType) {
      case DateRangeType.allTime:
        return (null, null);
      case DateRangeType.custom:
        return (_dateOnly(customStartDate), _dateOnly(customEndDate));
      case DateRangeType.last7Days || DateRangeType.last30Days:
        final today = _dateOnly(now ?? DateTime.now())!;
        final days = dateRangeType == DateRangeType.last7Days ? 6 : 29;
        return (today.subtract(Duration(days: days)), today);
    }
  }

  static DateTime? _dateOnly(DateTime? date) =>
      date == null ? null : DateTime(date.year, date.month, date.day);

  static bool _dateMatches(String dateStr, DateTime? start, DateTime? end) {
    final parts = dateStr.split('-');
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    return (start == null || !date.isBefore(start)) &&
        (end == null || !date.isAfter(end));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InsightsFilter &&
          runtimeType == other.runtimeType &&
          dateRangeType == other.dateRangeType &&
          customStartDate == other.customStartDate &&
          customEndDate == other.customEndDate &&
          subjectId == other.subjectId &&
          component == other.component;

  @override
  int get hashCode => Object.hash(
    dateRangeType,
    customStartDate,
    customEndDate,
    subjectId,
    component,
  );
}
