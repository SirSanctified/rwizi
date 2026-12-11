import 'package:flutter/widgets.dart';

// Spacing, corner radii, motion and window sizes.
//
// These are compile-time constants rather than ThemeExtension fields: they
// don't change between light and dark, and a constant keeps widgets const.
// `const EdgeInsets.all(RwSpace.md)` compiles; a value read from the theme
// with a BuildContext could never be const.

/// Spacing on a 4-point scale.
abstract final class RwSpace {
  /// 4. Between an icon and its label.
  static const double xxs = 4;

  /// 8. Between lines that belong together.
  static const double xs = 8;

  /// 12. Between rows in a group.
  static const double sm = 12;

  /// 16. Inside cards and between groups.
  static const double md = 16;

  /// 20. The left and right edges of every phone screen.
  static const double screen = 20;

  /// 24. Between sections, and the padding inside buttons.
  static const double lg = 24;

  /// 32. Above a screen's main action.
  static const double xl = 32;

  /// 48. Large breaks, such as above an empty-state illustration.
  static const double xxl = 48;
}

/// Corner radii, matched to the designs.
abstract final class RwRadius {
  /// 8. Skeleton bars and small badges.
  static const double sm = 8;

  /// 14. Text fields, code boxes and 44 to 48 dp buttons.
  static const double md = 14;

  /// 16. Full-size 52 dp buttons and keypad keys.
  static const double lg = 16;

  /// 20. Panels and cards on Home and Activity.
  static const double xl = 20;

  /// 24. The Rwizi card, dialogs and the tops of bottom sheets.
  static const double xxl = 24;

  /// Fully round ends: chips and the tab indicator.
  static const double pill = 999;
}

/// Durations and curves for movement.
abstract final class RwMotion {
  /// 120 ms. Presses and small state changes.
  static const Duration fast = Duration(milliseconds: 120);

  /// 220 ms. Things appearing and disappearing.
  static const Duration medium = Duration(milliseconds: 220);

  /// 320 ms. Moves across the screen, such as a sheet sliding up.
  static const Duration slow = Duration(milliseconds: 320);

  /// Starts fast and settles. The default for anything entering.
  static const Curve standard = Curves.easeOutCubic;

  /// Eases in and out. For something moving from one place to another.
  static const Curve emphasized = Curves.easeInOutCubic;

  /// [duration], or zero when the person has asked their phone to reduce
  /// motion (Remove Animations on Android, Reduce Motion on iOS).
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Window size classes from the designs. Layout follows the window width,
/// not the device type: a phone in landscape can be medium, and a tablet in
/// split view can be compact.
enum RwWindowSize {
  /// Under 600 dp. Bottom tab bar, one column.
  compact,

  /// 600 to 839 dp. Navigation rail, dashboard in two columns.
  medium,

  /// 840 dp and up. Extended rail; Activity shows list and detail side by
  /// side.
  expanded;

  /// The narrowest width that counts as [medium].
  static const double mediumMin = 600;

  /// The narrowest width that counts as [expanded].
  static const double expandedMin = 840;

  /// The size class for a width in logical pixels.
  static RwWindowSize forWidth(double width) {
    if (width >= expandedMin) return expanded;
    if (width >= mediumMin) return medium;
    return compact;
  }

  /// The size class of the current window. Uses `MediaQuery.sizeOf`, so the
  /// widget rebuilds only when the size changes, not on every MediaQuery
  /// change such as the keyboard opening.
  static RwWindowSize of(BuildContext context) =>
      forWidth(MediaQuery.sizeOf(context).width);
}
