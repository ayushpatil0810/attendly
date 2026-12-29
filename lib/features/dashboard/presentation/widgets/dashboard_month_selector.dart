import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_icons.dart';
import 'package:attendly/core/theme/app_typography.dart';

/// Compact Apple HIG capsule month switcher for browsing monthly attendance.
class DashboardMonthSelector extends StatelessWidget {
  const DashboardMonthSelector({
    super.key,
    required this.selectedMonth,
    required this.canGoNext,
    required this.onPreviousMonth,
    this.onNextMonth,
  });

  final DateTime selectedMonth;
  final bool canGoNext;
  final VoidCallback onPreviousMonth;
  final VoidCallback? onNextMonth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final monthLabel = DateFormat('MMMM yyyy').format(selectedMonth);

    return Semantics(
      container: true,
      label: 'Selected month: $monthLabel',
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceSubtle.withValues(
            alpha: colors.isDark ? 0.65 : 0.85,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.border.withValues(alpha: colors.isDark ? 0.35 : 0.55),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: onPreviousMonth,
              icon: AppIcon(
                AppIcons.back,
                size: 16,
                color: colors.textPrimary,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              visualDensity: VisualDensity.compact,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 124),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  monthLabel,
                  textAlign: TextAlign.center,
                  style: AppTypography.footnote.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: canGoNext ? onNextMonth : null,
              icon: AppIcon(
                AppIcons.forward,
                size: 16,
                color: canGoNext ? colors.textPrimary : colors.textTertiary,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
