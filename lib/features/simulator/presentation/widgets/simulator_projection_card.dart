import 'package:flutter/material.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_motion.dart';
import 'package:attendly/core/theme/app_typography.dart';
import 'package:attendly/features/attendance/domain/entities/attendance_calculation_method.dart';
import 'package:attendly/features/attendance/domain/entities/simulator_projection.dart';
import 'package:attendly/features/attendance/domain/entities/threshold_status.dart';
import 'package:attendly/features/attendance/domain/services/attendance_action_helper.dart';

/// Distinct sandbox-first projection card featuring an editorial left-aligned
/// percentage, delta pill, horizontal threshold meter with ghost baseline bar,
/// and bottom takeaway strip — visually distinct from Home's circular gauge.
class SimulatorProjectionCard extends StatelessWidget {
  const SimulatorProjectionCard({super.key, required this.projection});

  final SimulatorProjection projection;

  Color _getStatusColor(BuildContext context) {
    final colors = context.colors;
    final projected = projection.projectedSummary;
    switch (projected.thresholdStatus) {
      case ThresholdStatus.meeting:
        return colors.present;
      case ThresholdStatus.below:
        return colors.absent;
      case ThresholdStatus.notAvailable:
        if (projected.availability.isProvisional) {
          return colors.accentOrange;
        }
        return colors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final baseline = projection.baselineSummary;
    final projected = projection.projectedSummary;
    final hasSimulated = projection.hasSimulatedSessions;
    final delta = projection.percentageDifference;
    final statusColor = _getStatusColor(context);
    final isAvailable = projected.isAvailable;
    final isProvisional = projected.isProvisional;

    final baselineRatio = baseline.overallPercentage != null
        ? (baseline.overallPercentage! / 100.0).clamp(0.0, 1.0)
        : 0.0;
    final projectedRatio = projected.overallPercentage != null
        ? (projected.overallPercentage! / 100.0).clamp(0.0, 1.0)
        : 0.0;
    final thresholdRatio = projected.threshold.clamp(0.0, 1.0);

    final hasBothComponents =
        projected.lectureConducted > 0 && projected.labConducted > 0;

    final actionable = AttendanceActionHelper.calculateActionableInsight(
      present: projected.totalPresent,
      conducted: projected.totalConducted,
      threshold: projected.threshold,
    );

    final takeaway = _buildTakeaway(
      context,
      baselineThresholdPercent: baseline.thresholdPercent,
      actionable: actionable,
      isAvailable: isAvailable,
      isProvisional: isProvisional,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.border.withValues(alpha: colors.isDark ? 0.5 : 0.7),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: colors.isDark ? 0.25 : 0.04,
            ),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Editorial Top Row: left-aligned big % + right-aligned delta/status pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasSimulated
                                ? 'PROJECTED ATTENDANCE'
                                : 'BASELINE ATTENDANCE',
                            style: AppTypography.caption2.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              projected.formattedPercentage,
                              style: AppTypography.heroNumber.copyWith(
                                fontSize: 42,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.4,
                                color: isAvailable || isProvisional
                                    ? colors.textPrimary
                                    : colors.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _TopRightBadge(
                          hasSimulated: hasSimulated,
                          delta: delta,
                          status: projected.thresholdStatus,
                          isProvisional: isProvisional,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hasSimulated
                              ? 'from ${baseline.formattedPercentage}'
                              : 'Target ${baseline.thresholdPercent}%',
                          style: AppTypography.caption2.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. Horizontal Threshold Meter Bar with ghost baseline + target pin
                LayoutBuilder(
                  builder: (context, constraints) {
                    final barWidth = constraints.maxWidth;
                    const barHeight = 14.0;
                    const pinWidth = 2.5;
                    const labelWidth = 36.0;
                    final pinX = (barWidth * thresholdRatio)
                        .clamp(0.0, barWidth - pinWidth);
                    final labelLeft = (pinX + pinWidth / 2 - labelWidth / 2)
                        .clamp(0.0, (barWidth - labelWidth).clamp(0.0, barWidth));
                    final animDuration = AppMotion.duration(
                      context,
                      const Duration(milliseconds: 320),
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 22,
                          width: double.infinity,
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              // Track
                              Container(
                                height: barHeight,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: colors.track,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ),
                              // Subtle baseline ghost fill when simulating
                              if (hasSimulated &&
                                  baseline.overallPercentage != null &&
                                  baselineRatio > 0)
                                Container(
                                  height: barHeight,
                                  width: (barWidth * baselineRatio)
                                      .clamp(0.0, barWidth),
                                  decoration: BoxDecoration(
                                    color: colors.textSecondary.withValues(
                                      alpha: colors.isDark ? 0.24 : 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                              // Animated projected fill
                              if (isAvailable || isProvisional)
                                AnimatedContainer(
                                  duration: animDuration,
                                  curve: Curves.easeOutCubic,
                                  height: barHeight,
                                  width: projectedRatio > 0
                                      ? (barWidth * projectedRatio)
                                          .clamp(0.0, barWidth)
                                      : 0.0,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                              // Vertical Target Threshold Pin
                              Positioned(
                                left: pinX,
                                top: 0,
                                bottom: 0,
                                child: Container(
                                  width: pinWidth,
                                  decoration: BoxDecoration(
                                    color: colors.textPrimary,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 15,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              Positioned(
                                left: labelLeft,
                                width: labelWidth,
                                child: Text(
                                  '${baseline.thresholdPercent}%',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.caption2.copyWith(
                                    color: colors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),

                // 3. Compact Actual vs Projected ratios
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Actual ${baseline.totalPresent}/${baseline.totalConducted} (${baseline.formattedPercentage})',
                        style: AppTypography.caption1.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Projected ${projected.totalPresent}/${projected.totalConducted}',
                      style: AppTypography.caption1.copyWith(
                        color: hasSimulated
                            ? colors.textPrimary
                            : colors.textSecondary,
                        fontWeight:
                            hasSimulated ? FontWeight.w700 : FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),

                if (hasBothComponents) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _ComponentTag(
                        label: 'Lecture',
                        present: projected.lecturePresent,
                        conducted: projected.lectureConducted,
                        pct: projected.lecturePercentage,
                      ),
                      _ComponentTag(
                        label: 'Lab',
                        present: projected.labPresent,
                        conducted: projected.labConducted,
                        pct: projected.labPercentage,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 4. Bottom Takeaway Strip + Calculation Policy Info
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: colors.divider.withValues(alpha: colors.isDark ? 0.5 : 0.7),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
            child: Row(
              children: [
                AppIcon(takeaway.icon, size: 15, color: takeaway.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    takeaway.text,
                    style: AppTypography.footnote.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Tooltip(
                  message: baseline.calculationMethod ==
                          AttendanceCalculationMethod.componentAverage
                      ? 'Calculated using 50/50 Lecture & Lab split'
                      : 'Calculated using raw Present / Conducted ratio (equal weight)',
                  triggerMode: TooltipTriggerMode.tap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: AppTypography.caption1.copyWith(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    child: AppIcon(
                      AppIcons.info,
                      size: 16,
                      color: colors.textTertiary,
                      semanticLabel: 'Calculation method information',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ({IconData icon, Color color, String text}) _buildTakeaway(
    BuildContext context, {
    required int baselineThresholdPercent,
    required ActionableClassCount? actionable,
    required bool isAvailable,
    required bool isProvisional,
  }) {
    final colors = context.colors;

    if (projection.improvedToThreshold) {
      return (
        icon: AppIcons.checkCircle,
        color: colors.present,
        text: 'Reaches your $baselineThresholdPercent% target',
      );
    }

    if (projection.droppedBelowThreshold) {
      return (
        icon: AppIcons.alert,
        color: colors.absent,
        text: 'Drops below your $baselineThresholdPercent% target',
      );
    }

    if (isProvisional) {
      return (
        icon: AppIcons.info,
        color: colors.accentOrange,
        text: 'Combined available when both components have sessions.',
      );
    }

    if (actionable != null &&
        isAvailable &&
        projection.baselineSummary.calculationMethod !=
            AttendanceCalculationMethod.componentAverage) {
      return (
        icon: actionable.isAboveOrAtTarget
            ? AppIcons.checkCircle
            : AppIcons.alert,
        color: actionable.isAboveOrAtTarget ? colors.present : colors.absent,
        text: actionable.headlineText,
      );
    }

    return (
      icon: AppIcons.insights,
      color: colors.brandPrimary,
      text: 'Mark hypothetical classes below to preview impact.',
    );
  }
}

class _TopRightBadge extends StatelessWidget {
  const _TopRightBadge({
    required this.hasSimulated,
    required this.delta,
    required this.status,
    required this.isProvisional,
  });

  final bool hasSimulated;
  final double? delta;
  final ThresholdStatus status;
  final bool isProvisional;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final String label;
    final Color accent;
    IconData? icon;

    if (hasSimulated && delta != null) {
      if (delta!.abs() < 0.05) {
        label = '0.0%';
        accent = colors.textSecondary;
      } else if (delta! > 0) {
        label = '+${delta!.toStringAsFixed(1)}%';
        accent = colors.present;
        icon = Icons.trending_up_rounded;
      } else {
        label = '${delta!.toStringAsFixed(1)}%';
        accent = colors.absent;
        icon = Icons.trending_down_rounded;
      }
    } else if (isProvisional) {
      label = 'Provisional';
      accent = colors.accentOrange;
    } else if (status == ThresholdStatus.meeting) {
      label = 'On Target';
      accent = colors.present;
    } else if (status == ThresholdStatus.below) {
      label = 'Below Target';
      accent = colors.absent;
    } else {
      label = 'No Data';
      accent = colors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: colors.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.caption1.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComponentTag extends StatelessWidget {
  const _ComponentTag({
    required this.label,
    required this.present,
    required this.conducted,
    this.pct,
  });

  final String label;
  final int present;
  final int conducted;
  final double? pct;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pctText = pct != null
        ? ' • ${pct == pct!.roundToDouble() ? pct!.toInt() : pct!.toStringAsFixed(1)}%'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle.withValues(
          alpha: colors.isDark ? 0.6 : 0.8,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $present/$conducted$pctText',
        style: AppTypography.caption2.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
