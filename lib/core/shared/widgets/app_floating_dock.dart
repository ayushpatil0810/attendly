import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';

/// Floating pill-shaped navigation dock inspired by modern mobile aesthetics.
///
/// Floats above the screen bottom with a rich brand-colored capsule, soft ambient
/// shadow, and fluid expanding-pill active tab state.
class AppFloatingDock extends StatelessWidget {
  const AppFloatingDock({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onQuickLogPressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onQuickLogPressed;

  // Strict concentric geometry:
  // innerRadius = outerRadius - dockPadding (32.0 - 6.0 = 26.0)
  static const double outerRadius = 32.0;
  static const double dockPadding = 6.0;
  static const double innerRadius = outerRadius - dockPadding; // 26.0
  static const double dockHeight = 62.0;
  static const double innerHeight = dockHeight - (dockPadding * 2); // 50.0

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      top: false,
      left: false,
      right: false,
      bottom: bottomInset == 0,
      child: RepaintBoundary(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            bottomInset > 0 ? bottomInset + 4 : 16,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(outerRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: dockHeight,
                padding: const EdgeInsets.all(dockPadding),
                decoration: BoxDecoration(
                  color: (colors.isDark
                          ? const Color(0xFF1E1E22)
                          : Colors.white)
                      .withValues(alpha: colors.isDark ? 0.88 : 0.92),
                  borderRadius: BorderRadius.circular(outerRadius),
                  border: Border.all(
                    color: colors.isDark
                        ? const Color(0xFF3F3F46).withValues(alpha: 0.6)
                        : colors.border.withValues(alpha: 0.7),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: colors.isDark ? 0.45 : 0.08,
                      ),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: colors.isDark ? 0.06 : 0.04,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _DockItem(
                    key: const Key('dock_tab_home'),
                    icon: AppIcons.home,
                    selectedIcon: AppIcons.homeFill,
                    label: 'Home',
                    isSelected: currentIndex == 0,
                    onTap: () => onDestinationSelected(0),
                  ),
                  _DockItem(
                    key: const Key('dock_tab_subjects'),
                    icon: AppIcons.subjects,
                    selectedIcon: AppIcons.subjectsFill,
                    label: 'Subjects',
                    isSelected: currentIndex == 1,
                    onTap: () => onDestinationSelected(1),
                  ),
                  _QuickLogButton(
                    key: const Key('quick_log_dock_button'),
                    onPressed: onQuickLogPressed,
                  ),
                  _DockItem(
                    key: const Key('dock_tab_history'),
                    icon: AppIcons.history,
                    selectedIcon: AppIcons.historyFill,
                    label: 'History',
                    isSelected: currentIndex == 2,
                    onTap: () => onDestinationSelected(2),
                  ),
                  _DockItem(
                    key: const Key('dock_tab_settings'),
                    icon: AppIcons.settings,
                    selectedIcon: AppIcons.settingsFill,
                    label: 'Settings',
                    isSelected: currentIndex == 3,
                    onTap: () => onDestinationSelected(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);

    final selectedBg = colors.isDark
        ? Colors.white.withValues(alpha: 0.22)
        : const Color(0xFF09090B).withValues(alpha: 0.08);
    final itemBg = isSelected ? selectedBg : selectedBg.withValues(alpha: 0.0);

    final selectedFg = colors.isDark ? Colors.white : colors.textPrimary;
    final unselectedFg = colors.isDark
        ? Colors.white.withValues(alpha: 0.70)
        : colors.textSecondary;

    return Semantics(
      button: true,
      label: '$label tab',
      selected: isSelected,
      child: GestureDetector(
        onTap: () {
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: AppFloatingDock.innerHeight,
          padding: EdgeInsets.symmetric(
            horizontal: isSelected ? 12 : 8,
          ),
          decoration: BoxDecoration(
            color: itemBg,
            borderRadius: BorderRadius.circular(AppFloatingDock.innerRadius),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppIcon(
                isSelected ? selectedIcon : icon,
                color: isSelected ? selectedFg : unselectedFg,
                size: 21,
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: isSelected
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(width: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: selectedFg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  letterSpacing: -0.2,
                                ),
                                maxLines: 1,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickLogButton extends StatefulWidget {
  const _QuickLogButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_QuickLogButton> createState() => _QuickLogButtonState();
}

class _QuickLogButtonState extends State<_QuickLogButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final buttonBg = colors.isDark ? Colors.white : const Color(0xFF18181B);
    final iconColor = colors.isDark ? const Color(0xFF18181B) : Colors.white;

    return Semantics(
      button: true,
      label: 'Quick log attendance',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: () {
          widget.onPressed();
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _isPressed ? 0.90 : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 100),
          curve: Curves.easeOutCubic,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: buttonBg,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: colors.isDark ? 0.14 : 0.18,
                  ),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIcons.add,
              color: iconColor,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

/// Side navigation for medium and expanded windows. Same destinations as
/// the phone dock, with Quick Log at the top of the rail.
class AppSideRail extends StatelessWidget {
  const AppSideRail({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onQuickLogPressed,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onQuickLogPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.dockBackground,
        border: Border(right: BorderSide(color: colors.divider)),
      ),
      child: SafeArea(
        child: SizedBox(
          width: 96,
          child: Column(
            children: [
              const SizedBox(height: 16),
              _QuickLogButton(
                key: const Key('quick_log_dock_button'),
                onPressed: onQuickLogPressed,
              ),
              const SizedBox(height: 16),
              _RailItem(
                key: const Key('dock_tab_home'),
                icon: AppIcons.home,
                selectedIcon: AppIcons.homeFill,
                label: 'Home',
                isSelected: currentIndex == 0,
                onTap: () => onDestinationSelected(0),
              ),
              const SizedBox(height: 8),
              _RailItem(
                key: const Key('dock_tab_subjects'),
                icon: AppIcons.subjects,
                selectedIcon: AppIcons.subjectsFill,
                label: 'Subjects',
                isSelected: currentIndex == 1,
                onTap: () => onDestinationSelected(1),
              ),
              const SizedBox(height: 8),
              _RailItem(
                key: const Key('dock_tab_history'),
                icon: AppIcons.history,
                selectedIcon: AppIcons.historyFill,
                label: 'History',
                isSelected: currentIndex == 2,
                onTap: () => onDestinationSelected(2),
              ),
              const SizedBox(height: 8),
              _RailItem(
                key: const Key('dock_tab_settings'),
                icon: AppIcons.settings,
                selectedIcon: AppIcons.settingsFill,
                label: 'Settings',
                isSelected: currentIndex == 3,
                onTap: () => onDestinationSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$label tab',
      selected: isSelected,
      child: GestureDetector(
        onTap: () {
          onTap();
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 64,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.brandPrimarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                isSelected ? selectedIcon : icon,
                color:
                    isSelected ? colors.brandPrimary : colors.textSecondary,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? colors.brandPrimary
                      : colors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
