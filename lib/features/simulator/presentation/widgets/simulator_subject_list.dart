import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:attendly/core/shared/widgets/app_empty_state.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_typography.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendly/features/attendance/domain/entities/component_attendance_summary.dart';
import 'package:attendly/features/attendance/domain/entities/hypothetical_session.dart';
import 'package:attendly/features/attendance/domain/entities/session_component.dart';
import 'package:attendly/features/attendance/domain/entities/simulator_projection.dart';
import 'package:attendly/features/attendance/domain/entities/subject_attendance_summary.dart';
import 'package:attendly/features/attendance/domain/entities/threshold_status.dart';
import 'package:attendly/features/attendance/presentation/widgets/attendance_action_button.dart';
import 'package:attendly/features/simulator/presentation/providers/simulator_providers.dart';
import 'package:attendly/features/subjects/domain/entities/subject.dart';
import 'package:attendly/features/subjects/presentation/providers/subjects_provider.dart';

/// Simulator subject list with 1-tap full-day quick scenarios and QuickLogSheet-style
/// subject cards powered by Attendly's native [AttendanceActionButton].
class SimulatorSubjectList extends ConsumerWidget {
  const SimulatorSubjectList({super.key, required this.projection});

  final SimulatorProjection projection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final subjectsAsync = ref.watch(activeSemesterSubjectsProvider);
    final hypotheticalSessions = ref.watch(simulatorControllerProvider);
    final subjects = subjectsAsync.asData?.value ?? [];

    if (subjects.isEmpty) {
      return AppEmptyState(
        title: 'No Subjects Added',
        description:
            'Add subjects to your semester to simulate future attendance.',
        icon: AppIcon(
          AppIcons.subjects,
          size: 28,
          color: colors.textSecondary,
        ),
      );
    }

    final baseMap = {
      for (final s in projection.baselineSummary.subjectSummaries)
        s.subjectId: s,
    };
    final projMap = {
      for (final s in projection.projectedSummary.subjectSummaries)
        s.subjectId: s,
    };

    // Group hypothetical sessions by subjectId -> component -> status count
    final simCounts =
        <int, Map<SessionComponent, ({int present, int absent})>>{};
    for (final HypotheticalSession s in hypotheticalSessions) {
      final compMap = simCounts.putIfAbsent(s.subjectId, () => {});
      final current = compMap[s.component] ?? (present: 0, absent: 0);
      compMap[s.component] = s.isPresent
          ? (present: current.present + 1, absent: current.absent)
          : (present: current.present, absent: current.absent + 1);
    }

    final controller = ref.read(simulatorControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1-Tap Quick Scenarios strip (distinct to the Simulator)
        Row(
          children: [
            Expanded(
              child: _QuickScenarioPill(
                label: 'Attend 1 each',
                icon: AppIcons.check,
                accentColor: colors.present,
                onTap: () {
                  HapticFeedback.lightImpact();
                  controller.addOnePerSubject(
                    subjects: subjects,
                    status: AttendanceStatus.present,
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickScenarioPill(
                label: 'Miss 1 each',
                icon: AppIcons.close,
                accentColor: colors.absent,
                onTap: () {
                  HapticFeedback.lightImpact();
                  controller.addOnePerSubject(
                    subjects: subjects,
                    status: AttendanceStatus.absent,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Simulate Classes',
                style: AppTypography.headline.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              projection.hasSimulatedSessions
                  ? '${projection.simulatedCount} simulated'
                  : 'Tap to preview',
              style: AppTypography.footnote.copyWith(
                color: projection.hasSimulatedSessions
                    ? colors.brandPrimary
                    : colors.textSecondary,
                fontWeight: projection.hasSimulatedSessions
                    ? FontWeight.w600
                    : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Subject cards styled identically to QuickLogSheet._SubjectLogCard
        for (var i = 0; i < subjects.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _SimulatorSubjectCard(
            key: ValueKey('sim_subject_${subjects[i].id}'),
            subject: subjects[i],
            baseSummary: baseMap[subjects[i].id],
            projSummary: projMap[subjects[i].id],
            componentCounts: simCounts[subjects[i].id] ?? const {},
            onAdd: (component, status) {
              controller.addSession(
                subjectId: subjects[i].id,
                component: component,
                status: status,
              );
            },
            onDecrement: (component, status) {
              controller.removeLastMatchingSession(
                subjectId: subjects[i].id,
                component: component,
                status: status,
              );
            },
          ),
        ],
      ],
    );
  }
}

class _QuickScenarioPill extends StatelessWidget {
  const _QuickScenarioPill({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: '$label across all subjects',
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.border.withValues(
                  alpha: colors.isDark ? 0.55 : 0.75,
                ),
                width: 0.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: colors.isDark ? 0.2 : 0.03,
                  ),
                  blurRadius: 8,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(icon, size: 15, color: accentColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.footnote.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SimulatorSubjectCard extends StatelessWidget {
  const _SimulatorSubjectCard({
    super.key,
    required this.subject,
    required this.baseSummary,
    required this.projSummary,
    required this.componentCounts,
    required this.onAdd,
    required this.onDecrement,
  });

  final Subject subject;
  final SubjectAttendanceSummary? baseSummary;
  final SubjectAttendanceSummary? projSummary;
  final Map<SessionComponent, ({int present, int absent})> componentCounts;
  final void Function(SessionComponent, AttendanceStatus) onAdd;
  final void Function(SessionComponent, AttendanceStatus) onDecrement;

  String _formatPct(SubjectAttendanceSummary? summary) {
    final pct = summary?.percentage;
    if (pct == null || summary?.isNotAvailable == true) return '—';
    return pct == pct.roundToDouble()
        ? '${pct.toInt()}%'
        : '${pct.toStringAsFixed(1)}%';
  }

  Color _pctColor(BuildContext context, SubjectAttendanceSummary? summary) {
    final colors = context.colors;
    if (summary == null || summary.totalConducted == 0) {
      return colors.textTertiary;
    }
    if (summary.isProvisional) return colors.accentOrange;
    if (summary.thresholdStatus == ThresholdStatus.below ||
        summary.hasComponentBelowThreshold) {
      return colors.absent;
    }
    if (summary.thresholdStatus == ThresholdStatus.meeting) {
      return colors.present;
    }
    return colors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasSimForSubject = componentCounts.values.any(
      (c) => c.present > 0 || c.absent > 0,
    );
    final basePct = _formatPct(baseSummary);
    final projPct = _formatPct(projSummary);
    final projColor = _pctColor(context, projSummary);
    final lectureCounts =
        componentCounts[SessionComponent.lecture] ?? (present: 0, absent: 0);
    final labCounts =
        componentCounts[SessionComponent.lab] ?? (present: 0, absent: 0);

    final double? subjectDelta = hasSimForSubject &&
            baseSummary?.percentage != null &&
            projSummary?.percentage != null
        ? projSummary!.percentage! - baseSummary!.percentage!
        : null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasSimForSubject
              ? colors.brandPrimary.withValues(
                  alpha: colors.isDark ? 0.7 : 0.65,
                )
              : colors.border.withValues(alpha: colors.isDark ? 0.5 : 0.7),
          width: hasSimForSubject ? 1.2 : 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: colors.isDark ? 0.25 : 0.03,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Subject Name & live Baseline → Projected percentage + delta chip
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    subject.name,
                    style: AppTypography.headline.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: colors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                if (hasSimForSubject)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        basePct,
                        style: AppTypography.footnote.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          '→',
                          style: AppTypography.footnote.copyWith(
                            color: colors.textTertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        projPct,
                        style: AppTypography.subhead.copyWith(
                          color: projColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (subjectDelta != null && subjectDelta.abs() >= 0.05) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (subjectDelta > 0
                                    ? colors.present
                                    : colors.absent)
                                .withValues(alpha: colors.isDark ? 0.18 : 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            subjectDelta > 0
                                ? '+${subjectDelta.toStringAsFixed(1)}'
                                : subjectDelta.toStringAsFixed(1),
                            style: AppTypography.caption2.copyWith(
                              color: subjectDelta > 0
                                  ? colors.present
                                  : colors.absent,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if ((baseSummary?.totalConducted ?? 0) > 0) ...[
                        Text(
                          '${baseSummary!.totalPresent}/${baseSummary!.totalConducted}',
                          style: AppTypography.caption1.copyWith(
                            color: colors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        basePct,
                        style: AppTypography.subhead.copyWith(
                          color: projColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: colors.divider.withValues(alpha: colors.isDark ? 0.4 : 0.7),
          ),

          // Lecture component block
          if (subject.lectureEnabled)
            _SimulatorComponentBlock(
              key: ValueKey('${subject.id}_${SessionComponent.lecture.name}'),
              subjectName: subject.name,
              component: SessionComponent.lecture,
              projComponentSummary: projSummary?.lectureSummary,
              simPresentCount: lectureCounts.present,
              simAbsentCount: lectureCounts.absent,
              onAdd: (status) => onAdd(SessionComponent.lecture, status),
              onDecrement: (status) =>
                  onDecrement(SessionComponent.lecture, status),
            ),

          if (subject.hasBothComponents)
            Divider(
              height: 0.5,
              thickness: 0.5,
              indent: 14,
              endIndent: 14,
              color: colors.divider.withValues(
                alpha: colors.isDark ? 0.35 : 0.55,
              ),
            ),

          // Lab component block
          if (subject.labEnabled)
            _SimulatorComponentBlock(
              key: ValueKey('${subject.id}_${SessionComponent.lab.name}'),
              subjectName: subject.name,
              component: SessionComponent.lab,
              projComponentSummary: projSummary?.labSummary,
              simPresentCount: labCounts.present,
              simAbsentCount: labCounts.absent,
              onAdd: (status) => onAdd(SessionComponent.lab, status),
              onDecrement: (status) =>
                  onDecrement(SessionComponent.lab, status),
            ),
        ],
      ),
    );
  }
}

class _SimulatorComponentBlock extends StatelessWidget {
  const _SimulatorComponentBlock({
    super.key,
    required this.subjectName,
    required this.component,
    required this.projComponentSummary,
    required this.simPresentCount,
    required this.simAbsentCount,
    required this.onAdd,
    required this.onDecrement,
  });

  final String subjectName;
  final SessionComponent component;
  final ComponentAttendanceSummary? projComponentSummary;
  final int simPresentCount;
  final int simAbsentCount;
  final ValueChanged<AttendanceStatus> onAdd;
  final ValueChanged<AttendanceStatus> onDecrement;

  String _formatComponentStats() {
    final c = projComponentSummary;
    if (c == null || c.conductedCount == 0) return '0/0 · —';
    final pct = c.percentage;
    if (pct == null) return '${c.presentCount}/${c.conductedCount} · —';
    final pctStr = pct == pct.roundToDouble()
        ? '${pct.toInt()}%'
        : '${pct.toStringAsFixed(1)}%';
    return '${c.presentCount}/${c.conductedCount} · $pctStr';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLecture = component == SessionComponent.lecture;
    final componentIcon = isLecture ? AppIcons.lecture : AppIcons.lab;
    final componentColor =
        isLecture ? colors.brandPrimary : colors.accentGreen;
    final hasSimulated = simPresentCount > 0 || simAbsentCount > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(componentIcon, size: 15, color: componentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  component.displayName,
                  style: AppTypography.subhead.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatComponentStats(),
                style: AppTypography.footnote.copyWith(
                  color: hasSimulated
                      ? colors.brandPrimary
                      : colors.textSecondary,
                  fontWeight: hasSimulated ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AttendanceActionButton(
                status: AttendanceStatus.present,
                count: simPresentCount,
                semanticSubjectName: subjectName,
                semanticComponentLabel: component.displayName,
                onTap: () => onAdd(AttendanceStatus.present),
                onDecrement: simPresentCount > 0
                    ? () => onDecrement(AttendanceStatus.present)
                    : null,
              ),
              AttendanceActionButton(
                status: AttendanceStatus.absent,
                count: simAbsentCount,
                semanticSubjectName: subjectName,
                semanticComponentLabel: component.displayName,
                onTap: () => onAdd(AttendanceStatus.absent),
                onDecrement: simAbsentCount > 0
                    ? () => onDecrement(AttendanceStatus.absent)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
