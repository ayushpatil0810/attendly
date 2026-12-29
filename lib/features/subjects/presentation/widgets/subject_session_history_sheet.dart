import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:attendly/core/shared/widgets/app_bottom_sheet.dart';
import 'package:attendly/core/shared/widgets/app_error_state.dart';
import 'package:attendly/core/shared/widgets/app_loading_state.dart';
import 'package:attendly/core/shared/widgets/app_segmented_control.dart';
import 'package:attendly/core/shared/widgets/apple/apple_inset_group.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_spacing.dart';
import 'package:attendly/core/theme/app_typography.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_session.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_status.dart';
import 'package:attendly/features/attendance/domain/entities/session_component.dart';
import 'package:attendly/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:attendly/features/attendance/presentation/widgets/session_form_sheet.dart';
import 'package:attendly/features/subjects/domain/entities/subject.dart';

Future<void> showSubjectSessionHistorySheet({
  required BuildContext context,
  required Subject subject,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: subject.name,
    child: SubjectSessionHistorySheet(subject: subject),
  );
}

class SubjectSessionHistorySheet extends ConsumerStatefulWidget {
  const SubjectSessionHistorySheet({super.key, required this.subject});

  final Subject subject;

  @override
  ConsumerState<SubjectSessionHistorySheet> createState() =>
      _SubjectSessionHistorySheetState();
}

class _SubjectSessionHistorySheetState
    extends ConsumerState<SubjectSessionHistorySheet> {
  SessionComponent? _componentFilter;

  DateTime? _parseSessionDate(String rawDate) {
    final parts = rawDate.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    final parsed = DateTime(y, m, d);
    if (parsed.year != y || parsed.month != m || parsed.day != d) return null;
    return parsed;
  }

  String _formatSessionDate(String rawDate) {
    final parsed = _parseSessionDate(rawDate);
    if (parsed == null) return rawDate;
    return DateFormat('EEE, d MMM yyyy').format(parsed);
  }

  String _formatMonthHeader(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null) return yearMonth;
    return DateFormat('MMMM yyyy').format(DateTime(y, m, 1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sessionsAsync = ref.watch(
      sessionsForSubjectProvider(widget.subject.id),
    );
    final showComponentFilter =
        widget.subject.lectureEnabled && widget.subject.labEnabled;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showComponentFilter) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: AppSegmentedControl<SessionComponent?>(
                items: const [
                  SegmentItem(value: null, label: 'All'),
                  SegmentItem(
                    value: SessionComponent.lecture,
                    label: 'Lectures',
                  ),
                  SegmentItem(
                    value: SessionComponent.lab,
                    label: 'Labs',
                  ),
                ],
                selectedValue: _componentFilter,
                onChanged: (value) {
                  setState(() => _componentFilter = value);
                },
              ),
            ),
          ],
          Flexible(
            child: sessionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: AppLoadingState(message: 'Loading session dates...'),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: AppErrorState(
                  message: 'Session dates could not load.',
                  onRetry: () => ref.invalidate(
                    sessionsForSubjectProvider(widget.subject.id),
                  ),
                ),
              ),
              data: (allSessions) {
                final filtered = _componentFilter == null
                    ? allSessions
                    : allSessions
                        .where((s) => s.component == _componentFilter)
                        .toList();

                if (filtered.isEmpty) {
                  final emptyTitle = _componentFilter == null
                      ? 'No sessions recorded yet'
                      : 'No ${_componentFilter!.displayName.toLowerCase()} sessions recorded yet';
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 40,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(
                            AppIcons.calendar,
                            size: 28,
                            color: colors.textTertiary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            emptyTitle,
                            textAlign: TextAlign.center,
                            style: AppTypography.subhead.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Logged lectures and labs for this subject will appear here by date.',
                            textAlign: TextAlign.center,
                            style: AppTypography.footnote.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final presentCount = filtered
                    .where((s) => s.status == AttendanceStatus.present)
                    .length;
                final absentCount = filtered.length - presentCount;

                // Group sessions by YYYY-MM preserving newest-first order
                final grouped = <String, List<AttendanceSession>>{};
                for (final session in filtered) {
                  final key = session.sessionDate.length >= 7
                      ? session.sessionDate.substring(0, 7)
                      : session.sessionDate;
                  grouped.putIfAbsent(key, () => []).add(session);
                }
                final monthKeys = grouped.keys.toList();

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                      child: Text(
                        '${filtered.length} ${filtered.length == 1 ? 'session' : 'sessions'} · $presentCount Present · $absentCount Absent',
                        style: AppTypography.footnote.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenHorizontal,
                          0,
                          AppSpacing.screenHorizontal,
                          24,
                        ),
                        itemCount: monthKeys.length,
                        itemBuilder: (context, index) {
                          final monthKey = monthKeys[index];
                          final monthSessions = grouped[monthKey]!;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  left: 4,
                                  top: index == 0 ? 4 : 16,
                                  bottom: 8,
                                ),
                                child: Text(
                                  _formatMonthHeader(monthKey),
                                  style: AppTypography.footnote.copyWith(
                                    color: colors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              AppleInsetGroup(
                                margin: EdgeInsets.zero,
                                dividerIndent: 54,
                                children: monthSessions.map((session) {
                                  return _SubjectSessionDateTile(
                                    key: ValueKey(session.id),
                                    session: session,
                                    formattedDate: _formatSessionDate(
                                      session.sessionDate,
                                    ),
                                    onTap: () {
                                      showSessionFormSheet(
                                        context: context,
                                        sessionToEdit: session,
                                      );
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectSessionDateTile extends StatelessWidget {
  const _SubjectSessionDateTile({
    super.key,
    required this.session,
    required this.formattedDate,
    required this.onTap,
  });

  final AttendanceSession session;
  final String formattedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPresent = session.status == AttendanceStatus.present;
    final statusColor = isPresent ? colors.present : colors.absent;
    final note = session.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    return Semantics(
      button: true,
      label:
          '$formattedDate, ${session.component.displayName}, ${session.status.displayName}${hasNote ? '. Note: $note' : ''}. Tap to edit.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    isPresent ? AppIcons.check : AppIcons.close,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formattedDate,
                        style: AppTypography.subhead.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasNote
                            ? '${session.component.displayName} · ${session.status.displayName} · $note'
                            : '${session.component.displayName} · ${session.status.displayName}',
                        style: AppTypography.caption1.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppIcon(
                  AppIcons.caretRight,
                  size: 16,
                  color: colors.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
