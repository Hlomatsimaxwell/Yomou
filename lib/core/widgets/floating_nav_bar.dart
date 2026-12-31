import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:yomou/core/theme/amoled.dart';
import 'package:yomou/core/theme/layout.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

/// Line/fill glyph pair per tab, shared by the floating bar, solid bar and
/// side rail so the three navigation shapes can never drift into showing
/// different icons for the same tab. History and Updates repeat one glyph
/// because MDI has no filled cut of them.
(IconData, IconData) navTabIcons(int index) => switch (index) {
  0 => (MdiIcons.history, MdiIcons.history),
  1 => (MdiIcons.heartOutline, MdiIcons.heart),
  2 => (MdiIcons.lightbulbOutline, MdiIcons.lightbulb),
  3 => (MdiIcons.compassOutline, MdiIcons.compass),
  _ => (MdiIcons.rss, MdiIcons.rss),
};

String navTabLabel(BuildContext context, int index) {
  final l = AppLocalizations.of(context);
  return switch (index) {
    0 => l.history,
    1 => l.favorites,
    2 => l.suggestions,
    3 => l.explore,
    _ => l.updates,
  };
}

/// Updates icon with its unread-count badge.
///
/// The count caps at `99+` and sits in a compact pill tucked against the
/// icon's top-right corner, so a large unread pile never stretches into a
/// wide slab that covers the RSS arcs or crowds the neighbouring tab.
class UpdatesBadgeIcon extends StatelessWidget {
  const UpdatesBadgeIcon({
    super.key,
    required this.badgeCount,
    required this.icon,
    required this.color,
    required this.accent,
    this.size = 24,
  });

  final int badgeCount;
  final IconData icon;
  final Color color;
  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = badgeCount > 99 ? '99+' : '$badgeCount';
    return Stack(
      // Unclipped so the badge can sit on the icon's top-right corner without
      // ever shifting the icon itself off the sibling baseline.
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Icon(icon, size: size, color: color),
        if (badgeCount > 0)
          Positioned(
            top: -4,
            right: -6,
            child: Container(
              alignment: Alignment.center,
              constraints: const BoxConstraints(minWidth: 16),
              padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badgeLabel,
                style: TextStyle(
                  color: ThemeData.estimateBrightnessForColor(accent) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black,
                  fontSize: 9,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The floating bottom navigation bar: an edge-to-edge pill beside a
/// matching-diameter round Continue button.
///
/// Geometry contract (pinned by `test/floating_nav_bar_test.dart`):
/// - Symmetric outer margins: [kBottomBarSideMargin] (20dp) with labels
///   hidden, [kFloatingPillLabelSideMargin] (8dp) with labels shown so the
///   active label capsule keeps its full slot width.
/// - Pill height == Continue circle diameter == [kBottomBarHeight] (64dp),
///   with the same shadow recipe on both so neither silhouette overhangs.
/// - Exactly 6dp between the pill's right edge and the circle's left edge.
/// - Labels hidden: the active indicator is a 48x48dp 1:1 circle with an 8dp
///   inset and a 24dp radius concentric with the pill's 32dp outer radius
///   (32 - 8 = 24), and icons are 26dp on even slots.
/// - Labels shown: the active indicator is a 50dp-tall stadium filling its 2x
///   slot (radius 25), with 24dp icons and the label beside the active icon.
///   No whole-row FittedBox in either mode.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.updatesCount,
    required this.accent,
    required this.currentIndex,
    required this.enabledTabs,
    required this.showNavLabels,
    required this.useFrostedGlass,
    required this.showFab,
    required this.onTabSelected,
    required this.fabBuilder,
  });

  final int updatesCount;
  final Color accent;
  final int currentIndex;
  final List<int> enabledTabs;
  final bool showNavLabels;
  final bool useFrostedGlass;
  final bool showFab;
  final ValueChanged<int> onTabSelected;
  final WidgetBuilder fabBuilder;

  @override
  Widget build(BuildContext context) {
    final sideMargin = showNavLabels
        ? kFloatingPillLabelSideMargin
        : kBottomBarSideMargin;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        bottom: true,
        child: Padding(
          padding: EdgeInsets.only(
            left: sideMargin,
            right: sideMargin,
            bottom: kBottomBarBottomMargin,
          ),
          // On phones the pill expands to fill everything left over after the
          // circle and the 6dp gap, so pill + circle span the width together
          // inside equal outer margins. On wide windows (not in the rail
          // layout) the pill keeps a bounded width and stays centred with the
          // circle rather than stretching across a tablet pane.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width >= 600
                        ? kFloatingPillMaxWidth
                        : double.infinity,
                  ),
                  child: _buildPill(context),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerRight,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: showFab
                      ? KeyedSubtree(
                          key: const ValueKey('continue-fab-slot'),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: KeyedSubtree(
                              key: const ValueKey('continue-fab'),
                              child: fabBuilder(context),
                            ),
                          ),
                        )
                      : const SizedBox(
                          key: ValueKey('fab-hidden'),
                          width: 0,
                          height: kBottomBarHeight,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPill(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final frosted = useFrostedGlass;
    final pillColor = frosted
        ? dark
              ? amoled(context, 0x661C1C1E)
              : Colors.white.withValues(alpha: 0.62)
        : dark
            ? amoled(context, 0xF21C1C1E)
            : Colors.white;
    final pillBorder = dark
        ? const Color(0x332C2C30)
        : Colors.black.withValues(alpha: 0.08);
    final pill = Container(
      key: const ValueKey('floating-nav-pill'),
      height: kBottomBarHeight,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: pillColor,
        borderRadius: BorderRadius.circular(kBottomBarHeight / 2),
        border: Border.all(color: pillBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _buildNavRow(context),
    );
    if (frosted) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(kBottomBarHeight / 2),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: pill,
        ),
      );
    }
    return pill;
  }

  Widget _buildNavRow(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < enabledTabs.length; i++) {
      final activeWithLabel =
          enabledTabs[i] == currentIndex && showNavLabels;
      children.add(
        Expanded(
          flex: activeWithLabel ? 2 : 1,
          child: _buildNavItem(context, enabledTabs[i]),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildNavItem(BuildContext context, int index) {
    final active = currentIndex == index;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = active
        ? accent
        : dark
            ? const Color(0xFF8E8E93)
            : const Color(0xFF49454F);
    final (line, fill) = navTabIcons(index);
    final labelMode = showNavLabels;
    final hasLabel = labelMode && active;
    // 64dp pill - 2*6dp padding - 2*1dp border = 50dp inner height. With
    // labels hidden the indicator is a 48x48 1:1 circle (8dp concentric
    // inset, radius 24); with labels shown it fills its 2x slot at 50dp tall
    // (radius 25), which is the original label-mode geometry.
    const innerHeight = kBottomBarHeight - 14;
    const circleSize = kBottomBarHeight - 16;
    final indicatorSize = labelMode ? innerHeight : circleSize;
    final iconSize = labelMode ? 24.0 : 26.0;

    final capsule = AnimatedContainer(
      key: ValueKey('nav-capsule-$index'),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: labelMode ? double.infinity : circleSize,
      height: indicatorSize,
      decoration: BoxDecoration(
        color: active
            ? accent.withValues(
                alpha: dark ? 0.26 : 0.16,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(indicatorSize / 2),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: hasLabel ? 8 : 0,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: 0.92,
                  end: 1,
                ).animate(animation),
                child: child,
              ),
            ),
            child: index == 4
                ? KeyedSubtree(
                    key: ValueKey<bool>(active),
                    child: UpdatesBadgeIcon(
                      badgeCount: updatesCount,
                      icon: active ? fill : line,
                      color: color,
                      accent: accent,
                      size: iconSize,
                    ),
                  )
                : Icon(
                    active ? fill : line,
                    key: ValueKey<bool>(active),
                    size: iconSize,
                    color: color,
                  ),
          ),
          if (hasLabel)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(left: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    navTabLabel(context, index),
                    softWrap: false,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(
      selected: active,
      button: true,
      label: navTabLabel(context, index),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: InkWell(
          key: ValueKey('nav-tab-$index'),
          onTap: () => onTabSelected(index),
          borderRadius: BorderRadius.circular(indicatorSize / 2),
          // Label mode: full-slot stadium (the icon + label row fits inside).
          // Icon-only: on a 360dp phone the slot is 47.2dp, so OverflowBox
          // keeps the 48dp circle a true 1:1 circle instead of an oval.
          child: labelMode
              ? capsule
              : Center(
                  child: OverflowBox(
                    minWidth: 0,
                    maxWidth: double.infinity,
                    child: capsule,
                  ),
                ),
        ),
      ),
    );
  }
}
