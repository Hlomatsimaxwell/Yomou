import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/core/theme/layout.dart';
import 'package:yomou/core/widgets/floating_nav_bar.dart';
import 'package:yomou/l10n/generated/app_localizations.dart';

/// Pins the floating bottom bar + Continue circle proportions from the
/// labels-hidden nav critic passes: generous 20dp outer margins inset from
/// card edges, flush 64dp pill height and circle diameter, a 6dp gap, a 1:1
/// 48x48dp active circle with concentric 8dp inset, 26dp icons on one even
/// baseline, and a fuller `99+` pill anchored on the RSS top-right corner.
/// Labels-shown mode keeps its original 8dp margins, full-slot 50dp active
/// capsule and 24dp icons (decoupled from the labels-hidden pass).
void main() {
  const screenSize = Size(360, 800);
  const accent = Color(0xFF6750A4);

  Future<void> pumpBar(
    WidgetTester tester, {
    int updatesCount = 0,
    int currentIndex = 0,
    bool showFab = true,
    bool showNavLabels = false,
    bool useFrostedGlass = false,
    Size size = screenSize,
    double bottomInset = 0,
    ValueChanged<int>? onTabSelected,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = FakeViewPadding(bottom: bottomInset);
    tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Stack(
            children: [
              FloatingNavBar(
                updatesCount: updatesCount,
                accent: accent,
                currentIndex: currentIndex,
                enabledTabs: const [0, 1, 2, 3, 4],
                showNavLabels: showNavLabels,
                useFrostedGlass: useFrostedGlass,
                showFab: showFab,
                onTabSelected: onTabSelected ?? (_) {},
                fabBuilder: (_) => const SizedBox(
                  width: kBottomBarHeight,
                  height: kBottomBarHeight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Rect pillRect(WidgetTester tester) =>
      tester.getRect(find.byKey(const ValueKey('floating-nav-pill')));

  Rect circleRect(WidgetTester tester) =>
      tester.getRect(find.byKey(const ValueKey('continue-fab')));

  Rect capsuleRect(WidgetTester tester, int tab) =>
      tester.getRect(find.byKey(ValueKey('nav-capsule-$tab')));

  Rect iconRect(WidgetTester tester, int tab) => tester.getRect(
        find
            .descendant(
              of: find.byKey(ValueKey('nav-tab-$tab')),
              matching: find.byType(Icon),
            )
            .first,
      );

  testWidgets('pill and circle are flush, inside 20dp margins and a 6dp gap', (
    tester,
  ) async {
    for (final frosted in [false, true]) {
      await pumpBar(tester, useFrostedGlass: frosted);

      final pill = pillRect(tester);
      final circle = circleRect(tester);

      expect(pill.height, kBottomBarHeight);
      expect(circle.size, const Size(64, 64));
      expect(circle.top, pill.top);
      expect(circle.bottom, pill.bottom);

      // Symmetric 20dp outer margins and the unchanged 6dp inner gap.
      expect(pill.left, kBottomBarSideMargin);
      expect(kBottomBarSideMargin, inInclusiveRange(16, 24));
      expect(screenSize.width - circle.right, pill.left);
      expect(circle.left - pill.right, 6);
      expect(pill.bottom, screenSize.height - kBottomBarBottomMargin);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('bar insets inside the cover card edges on the Samsung width', (
    tester,
  ) async {
    // Samsung A71 at 420dpi: 1080x2400 physical -> 411.43dp wide; cards on
    // History span x = 38..1042px (= 14.48dp..396.95dp).
    const width = 1080 / 2.625;
    await pumpBar(tester, size: Size(width, 800), currentIndex: 1);
    final pill = pillRect(tester);
    final circle = circleRect(tester);

    expect(pill.left, greaterThan(38 / 2.625));
    expect(circle.right, lessThan((1080 - 38) / 2.625));
    // Symmetric left/right insets relative to the card grid.
    expect(
      pill.left - (38 / 2.625),
      closeTo(((1080 - 38) / 2.625) - circle.right, 0.01),
    );
  });

  testWidgets('margins stay symmetric above a gesture-navigation inset', (
    tester,
  ) async {
    await pumpBar(tester, bottomInset: 24);
    final pill = pillRect(tester);
    final circle = circleRect(tester);
    expect(pill.left, kBottomBarSideMargin);
    expect(screenSize.width - circle.right, kBottomBarSideMargin);
    expect(pill.bottom, screenSize.height - 24 - kBottomBarBottomMargin);
    expect(circle.bottom, pill.bottom);
  });

  testWidgets('active indicator is a 1:1 circle with concentric 8dp inset', (
    tester,
  ) async {
    await pumpBar(tester, useFrostedGlass: true, currentIndex: 2);
    final pill = pillRect(tester);
    final active = capsuleRect(tester, 2);

    // 48x48 square with radius 24 = true 1:1 circle.
    expect(active.width, 48);
    expect(active.height, 48);
    expect(active.size.width / active.size.height, 1.0);
    expect(active.center.dy, pill.center.dy);
    expect(active.center.dx, iconRect(tester, 2).center.dx);

    final box = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('nav-capsule-2')),
    );
    final decoration = box.decoration! as BoxDecoration;
    expect((decoration.borderRadius! as BorderRadius).topLeft.x, 24);

    // At the leading slot, all outer insets are in the 6-8dp band: 8dp on
    // top/bottom (concentric with the 32dp pill radius) and ~6.6dp on the left
    // of a 360dp phone's 47.2dp slot.
    await pumpBar(tester, currentIndex: 0);
    final pillFirst = pillRect(tester);
    final firstCapsule = capsuleRect(tester, 0);
    expect(firstCapsule.top - pillFirst.top, closeTo(8, 0.01));
    expect(pillFirst.bottom - firstCapsule.bottom, closeTo(8, 0.01));
    expect(firstCapsule.left - pillFirst.left, inInclusiveRange(6, 8));

    // Inactive capsule slots match size so tab switches never resize it.
    for (final tab in [1, 3, 4]) {
      expect(capsuleRect(tester, tab).width, closeTo(firstCapsule.width, 0.01));
      expect(capsuleRect(tester, tab).height, closeTo(firstCapsule.height, 0.01));
    }
  });

  testWidgets('icons render at 26dp on an even single baseline and tabs tap', (
    tester,
  ) async {
    final tapped = <int>[];
    await pumpBar(tester, showNavLabels: false, onTabSelected: tapped.add);

    final centers = <Offset>[];
    for (final tab in [0, 1, 2, 3, 4]) {
      final finder = find
          .descendant(
            of: find.byKey(ValueKey('nav-tab-$tab')),
            matching: find.byType(Icon),
          )
          .first;
      final icon = tester.widget<Icon>(finder);
      final rect = tester.getRect(finder);
      expect(icon.size, 26);
      expect(rect.size, const Size(26, 26));
      centers.add(rect.center);
    }

    for (var i = 1; i < centers.length; i++) {
      // Same baseline (RSS icon never lifted) and even horizontal pitch.
      expect(centers[i].dy, closeTo(centers[0].dy, 0.01));
      expect(
        centers[i].dx - centers[i - 1].dx,
        closeTo(centers[1].dx - centers[0].dx, 0.01),
      );
    }

    await tester.tap(find.byKey(const ValueKey('nav-tab-3')));
    expect(tapped, [3]);
  });

  testWidgets('label mode keeps matched heights and never overflows', (
    tester,
  ) async {
    for (final width in [320.0, 360.0, 412.0]) {
      await pumpBar(
        tester,
        size: Size(width, 800),
        showNavLabels: true,
        currentIndex: 0,
        updatesCount: 120,
      );
      expect(tester.takeException(), isNull);
      final pill = pillRect(tester);
      final circle = circleRect(tester);
      expect(pill.height, kBottomBarHeight);
      expect(circle.top, pill.top);
      expect(circle.bottom, pill.bottom);
      // Reverted label-mode geometry: 8dp symmetric outer margins, 6dp gap,
      // active capsule fills its 2x slot at 50dp (~78%) tall, 24dp icons.
      expect(pill.left, kFloatingPillLabelSideMargin);
      expect(width - circle.right, kFloatingPillLabelSideMargin);
      expect(circle.left - pill.right, 6);
      final capsule = capsuleRect(tester, 0);
      expect(capsule.height / kBottomBarHeight, closeTo(0.78, 0.01));
      expect(capsule.width, greaterThan(width * 0.2));
      for (final tab in [0, 1, 2, 3, 4]) {
        final finder = find
            .descendant(
              of: find.byKey(ValueKey('nav-tab-$tab')),
              matching: find.byType(Icon),
            )
            .first;
        expect(tester.widget<Icon>(finder).size, 24);
      }
      expect(find.text('History'), findsWidgets);
    }
  });

  testWidgets('hiding Continue lets the pill reach the right margin', (
    tester,
  ) async {
    await pumpBar(tester, showFab: false);
    final pill = pillRect(tester);
    expect(pill.left, kBottomBarSideMargin);
    expect(screenSize.width - pill.right, kBottomBarSideMargin);
    expect(find.byKey(const ValueKey('continue-fab')), findsNothing);
  });

  testWidgets('badge caps at 99+ and anchors on the top-right corner', (
    tester,
  ) async {
    await pumpBar(tester, updatesCount: 142);
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('142'), findsNothing);

    final iconBox = iconRect(tester, 4);
    final badgeBox = tester.getRect(
      find.descendant(
        of: find.byType(UpdatesBadgeIcon),
        matching: find.byType(Container),
      ),
    );
    // Fuller pill (~13dp tall) with round stadium corners.
    expect(badgeBox.height, inInclusiveRange(12.0, 15.5));
    final badgeContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(UpdatesBadgeIcon),
        matching: find.byType(Container),
      ),
    );
    final badgeDeco = badgeContainer.decoration! as BoxDecoration;
    expect((badgeDeco.borderRadius! as BorderRadius).topLeft.x, greaterThanOrEqualTo(9));

    // Overlaps the RSS top-right corner rather than hovering above the arc:
    // starts slightly above icon top, reaches ~1/3 down it, extends past its
    // right edge, but stays above icon centre and never moves the icon itself.
    expect(badgeBox.top, lessThan(iconBox.top));
    expect(badgeBox.bottom, greaterThan(iconBox.top + iconBox.height * 0.25));
    expect(badgeBox.bottom, lessThan(iconBox.center.dy));
    expect(badgeBox.right, greaterThan(iconBox.right));
    expect(badgeBox.left, lessThan(iconBox.right));
    expect(iconBox.top, capsuleRect(tester, 4).top + 11); // icon centred in 48dp

    await pumpBar(tester, updatesCount: 99);
    expect(find.text('99'), findsOneWidget);
    expect(find.text('99+'), findsNothing);

    await pumpBar(tester, updatesCount: 100);
    expect(find.text('99+'), findsOneWidget);

    await pumpBar(tester, updatesCount: 0);
    expect(find.text('0'), findsNothing);
    expect(find.text('99+'), findsNothing);
  });
}
