import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';

class SegmentItem<T> {
  const SegmentItem({
    required this.value,
    required this.label,
    this.icon,
    this.description,
  });

  final T value;
  final String label;
  final Widget? icon;
  final String? description;
}

class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
  });

  final List<SegmentItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedIndex = items.indexWhere((item) => item.value == selectedValue);
    final activeBg = colors.isDark ? const Color(0xFF3F3F46) : colors.surface;
    final duration = AppMotion.duration(
      context,
      const Duration(milliseconds: 220),
    );
    final double alignmentX = items.length > 1 && selectedIndex >= 0
        ? -1.0 + (2.0 * selectedIndex / (items.length - 1))
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.track,
        borderRadius: AppRadius.lgBorder,
      ),
      child: Stack(
        children: [
          if (selectedIndex >= 0 && items.isNotEmpty)
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(alignmentX, 0.0),
                duration: duration,
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / items.length,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: activeBg,
                      borderRadius: AppRadius.mdBorder,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: colors.isDark ? 0.35 : 0.06,
                          ),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: items.map((item) {
              final isSelected = item.value == selectedValue;
              final fgColor =
                  isSelected ? colors.textPrimary : colors.textSecondary;

              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label,
                  child: GestureDetector(
                    onTap: () => onChanged(item.value),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 8,
                      ),
                      child: IconTheme.merge(
                        data: IconThemeData(color: fgColor),
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          style: AppTypography.labelMedium.copyWith(
                            color: fgColor,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (item.icon != null) ...[
                                item.icon!,
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  item.label,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
