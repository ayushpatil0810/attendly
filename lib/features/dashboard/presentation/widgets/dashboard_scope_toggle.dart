import 'package:flutter/material.dart';
import 'package:attendly/core/theme/app_colors.dart';
import 'package:attendly/core/theme/app_motion.dart';
import 'package:attendly/core/theme/app_typography.dart';

import '../providers/dashboard_scope_provider.dart';

/// Apple HIG segmented scope control (Overall vs Monthly) with a sliding thumb.
class DashboardScopeToggle extends StatelessWidget {
  const DashboardScopeToggle({
    super.key,
    required this.selectedScope,
    required this.onScopeChanged,
  });

  final DashboardAttendanceScope selectedScope;
  final ValueChanged<DashboardAttendanceScope> onScopeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final activeBg = colors.isDark ? const Color(0xFF3A3A3C) : Colors.white;
    final duration = AppMotion.duration(
      context,
      const Duration(milliseconds: 220),
    );
    final alignment = selectedScope == DashboardAttendanceScope.overall
        ? Alignment.centerLeft
        : Alignment.centerRight;

    return Semantics(
      container: true,
      label:
          'Attendance scope filter: ${selectedScope == DashboardAttendanceScope.overall ? "Overall" : "Monthly"} selected',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle.withValues(
            alpha: colors.isDark ? 0.7 : 0.85,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.border.withValues(alpha: colors.isDark ? 0.3 : 0.5),
            width: 0.5,
          ),
        ),
        child: IntrinsicWidth(
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedAlign(
                  alignment: alignment,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: activeBg,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: colors.isDark ? 0.3 : 0.08,
                            ),
                            blurRadius: 4,
                            offset: const Offset(0, 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: _ScopePillButton(
                      label: 'Overall',
                      isSelected:
                          selectedScope == DashboardAttendanceScope.overall,
                      duration: duration,
                      onTap: () {
                        onScopeChanged(DashboardAttendanceScope.overall);
                      },
                    ),
                  ),
                  Expanded(
                    child: _ScopePillButton(
                      label: 'Monthly',
                      isSelected:
                          selectedScope == DashboardAttendanceScope.monthly,
                      duration: duration,
                      onTap: () {
                        onScopeChanged(DashboardAttendanceScope.monthly);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScopePillButton extends StatelessWidget {
  const _ScopePillButton({
    required this.label,
    required this.isSelected,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: Curves.easeOutCubic,
            style: AppTypography.footnote.copyWith(
              color: isSelected ? colors.textPrimary : colors.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 12.5,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }
}
