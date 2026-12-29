import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:attendly/app/router/route_names.dart';
import 'package:attendly/core/shared/widgets/app_error_state.dart';
import 'package:attendly/core/shared/widgets/app_frame.dart';
import 'package:attendly/core/shared/widgets/app_loading_state.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_spacing.dart';
import 'package:attendly/core/theme/app_typography.dart';
import 'package:attendly/features/attendance/domain/entities/simulator_projection.dart';
import 'package:attendly/features/semesters/presentation/providers/semesters_provider.dart';
import 'package:attendly/features/simulator/presentation/providers/simulator_providers.dart';
import 'package:attendly/features/simulator/presentation/widgets/simulator_projection_card.dart';
import 'package:attendly/features/simulator/presentation/widgets/simulator_subject_list.dart';

class SimulatorScreen extends ConsumerWidget {
  const SimulatorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final projectionAsync = ref.watch(simulatorProjectionProvider);
    final projection = projectionAsync.asData?.value;
    final hasSimulated = projection?.hasSimulatedSessions ?? false;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: AppIcon(AppIcons.back, size: 20, color: colors.textPrimary),
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.homePath);
            }
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle.withValues(
                    alpha: colors.isDark ? 0.7 : 0.9,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.border.withValues(
                      alpha: colors.isDark ? 0.5 : 0.7,
                    ),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.insights,
                      size: 13,
                      color: colors.brandPrimary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'What-If Mode',
                      style: AppTypography.caption1.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: const SafeArea(
        top: false,
        child: AppFrame(
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              24,
            ),
            child: SimulatorContent(),
          ),
        ),
      ),
      bottomNavigationBar: hasSimulated && projection != null
          ? _SimulatorStickyBar(
              projection: projection,
              onReset: () {
                ref.read(simulatorControllerProvider.notifier).reset();
              },
            )
          : null,
    );
  }
}

class SimulatorContent extends ConsumerWidget {
  const SimulatorContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final activeSemester = ref.watch(activeSemesterProvider);
    final projectionAsync = ref.watch(simulatorProjectionProvider);
    final semesterLabel = activeSemester?.name ?? 'Active Semester';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Attendly signature Large Title header (matches Subjects, History, Settings)
        Text(
          'Attendance Simulator',
          style: AppTypography.title1.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$semesterLabel · Preview only, nothing is saved',
          style: AppTypography.footnote.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),

        projectionAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: AppLoadingState(message: 'Calculating projection...'),
            ),
          ),
          error: (e, _) => AppErrorState(
            message: 'The what-if could not be calculated.',
            onRetry: () => ref.invalidate(simulatorProjectionProvider),
          ),
          data: (projection) {
            if (projection == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No active semester selected.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SimulatorProjectionCard(projection: projection),
                const SizedBox(height: 24),
                SimulatorSubjectList(projection: projection),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SimulatorStickyBar extends StatelessWidget {
  const _SimulatorStickyBar({
    required this.projection,
    required this.onReset,
  });

  final SimulatorProjection projection;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final projected = projection.projectedSummary;
    final delta = projection.percentageDifference;

    final deltaColor = delta == null || delta.abs() < 0.05
        ? colors.textSecondary
        : (delta > 0 ? colors.present : colors.absent);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.divider.withValues(
              alpha: colors.isDark ? 0.6 : 0.8,
            ),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Projected ${projected.formattedPercentage}',
                            style: AppTypography.subhead.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (delta != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            delta >= 0
                                ? '+${delta.toStringAsFixed(1)}%'
                                : '${delta.toStringAsFixed(1)}%',
                            style: AppTypography.caption1.copyWith(
                              color: deltaColor,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${projection.simulatedCount} simulated · ${projection.simulatedPresentCount} P · ${projection.simulatedAbsentCount} A',
                      style: AppTypography.caption2.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Material(
                color: colors.surfaceSubtle.withValues(
                  alpha: colors.isDark ? 0.7 : 0.9,
                ),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: onReset,
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 40,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Center(
                        child: Text(
                          'Reset',
                          style: AppTypography.footnote.copyWith(
                            color: colors.absent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
