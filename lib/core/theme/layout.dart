import 'package:flutter/widgets.dart';

const double kBottomBarHeight = 64;

/// Width of the side navigation rail that replaces the bottom bar once the
/// window is wide enough for one.
///
/// Icon-only, at Material's 80. The rail used to carry a label under each icon
/// and was 88 for it, but a window wide enough for a rail is also wide enough
/// to put the tab's name in the content pane's own header -- so the rail says
/// which tab an icon is, and the header says which tab you are on. Each name
/// appears exactly once, and the rail gets the width a rail is normally given.
const double kNavRailWidth = 80;

/// Width of the settings category pane in the two-pane settings layout. Wide
/// enough for an icon plus a title and subtitle, narrow enough that the detail
/// pane still has room to be a readable column once the app's own rail is
/// taken off the front.
const double kSettingsCategoryPaneWidth = 320;

/// Symmetric outer side margins of the floating nav group (pill + Continue
/// circle) with labels hidden. 20dp insets the pill and circle just inside the
/// cover grid's card edges and keeps icon spacing tight rather than edge-to-edge.
const double kBottomBarSideMargin = 20;

/// Tighter outer margins with labels shown: the active label capsule keeps the
/// wider slot it had before the labels-hidden proportion pass.
const double kFloatingPillLabelSideMargin = 8;

const double kBottomBarBottomMargin = 8;

/// Least distance bottom-anchored chrome (the detail tray, settings lists)
/// keeps above the screen's physical bottom edge.
///
/// Some gesture-nav skins -- notably EMUI -- paint a translucent swipe strip
/// over the app without reporting a navigation-bar inset, so MediaQuery
/// padding.bottom stays 0 there and chrome would sit flush under the strip.
/// The floor keeps a comfortable gap on every device; a reported inset always
/// wins because callers take the larger of the two.
const double kBottomChromeClearance = 24;

/// Cap on the floating pill's width on wide (non-rail) windows so it doesn't
/// stretch edge-to-edge across a tablet pane. Phones (<600dp) expand freely.
const double kFloatingPillMaxWidth = 380;

/// Least strip of scrim a modal sheet must leave above itself.
///
/// A sheet whose content can grow to the window height otherwise fills the
/// screen, and a full-height sheet leaves nowhere for a tap outside to land:
/// the scrim is unreachable and the sheet can only be closed from inside it.
/// Sheets that cap their content subtract this from the height they are given,
/// so there is always somewhere to tap to dismiss.
const double kSheetOutsideGap = 48;

/// Extra breathing room below a list/grid so the floating bar never
/// permanently covers the last row once the user scrolls to the end.
/// = safe area + small gap. Kept minimal on purpose so content scrolls
/// underneath and around the floating pill instead of leaving a dead
/// background band at the bottom.
double bottomBarClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 36;

/// Top edge of the floating nav pill (measured from the screen bottom),
/// accounting for the safe area. The Continue FAB anchors just above this.
double bottomBarTopEdge(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom +
        kBottomBarBottomMargin +
        kBottomBarHeight;