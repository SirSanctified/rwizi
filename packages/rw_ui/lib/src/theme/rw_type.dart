import 'package:material_ui/material_ui.dart';

import 'rw_tokens.dart';

/// Rwizi's type scale: Manrope in six sizes, plus a button style.
///
/// The styles carry no colour. Text takes [RwTokens.ink] from the theme, and a
/// widget that needs another colour adds it with `copyWith(color: ...)`, so one
/// style works on any background.
///
/// Every style sets `letterSpacing` and `height` on purpose. Material's own
/// styles carry tracking such as 0.25 and 0.5, and [ThemeData] merges our
/// styles over them, so anything we leave out would leak through.
abstract final class RwType {
  /// The family declared in the app's pubspec.yaml, which bundles the font
  /// files. Nothing is downloaded at runtime.
  ///
  /// If the fonts ever move into the rw_ui package's own pubspec, every style
  /// here also needs `package: 'rw_ui'`, because Flutter files a package's
  /// fonts under `packages/rw_ui/Manrope`.
  static const String fontFamily = 'Manrope';

  static const List<FontFeature> _tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// 40, ExtraBold. Balances and the amount being sent. Tabular, because it
  /// is always money.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
    height: 1.1,
    fontFeatures: _tabularFigures,
  );

  /// 24, Bold. Screen titles such as "Send money".
  static const TextStyle headline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
  );

  /// 17, Bold. Section titles and app bar titles.
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.3,
  );

  /// 15, Medium. Everything people read.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.45,
  );

  /// 13, SemiBold. Field labels and small headings.
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.35,
  );

  /// 12, Medium. Dates, helper text and tab labels.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.35,
  );

  /// 15, ExtraBold. Button labels, as in the designs.
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    height: 1.2,
  );

  /// Maps the six styles onto Material's fifteen [TextTheme] slots, so stock
  /// widgets pick up Rwizi's type. The comments name the widgets that read
  /// each slot.
  static TextTheme textTheme(RwTokens t) {
    final TextStyle displayInk = display.copyWith(color: t.ink);
    final TextStyle headlineInk = headline.copyWith(color: t.ink);
    final TextStyle titleInk = title.copyWith(color: t.ink);
    final TextStyle bodyInk = body.copyWith(color: t.ink);
    return TextTheme(
      // Rwizi has one display size and one headline size.
      displayLarge: displayInk,
      displayMedium: displayInk,
      displaySmall: displayInk,
      headlineLarge: headlineInk,
      headlineMedium: headlineInk,
      headlineSmall: headlineInk,
      titleLarge: titleInk,
      titleMedium: titleInk,
      titleSmall: label.copyWith(color: t.ink),
      // What you type into a text field. The designs set entered text a
      // little heavier than reading text.
      bodyLarge: bodyInk.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: bodyInk, // the default for every Text widget
      bodySmall: caption.copyWith(color: t.inkMuted), // helper text
      labelLarge: button.copyWith(color: t.ink), // buttons, menus
      labelMedium: label.copyWith(color: t.ink),
      labelSmall: caption.copyWith(color: t.inkMuted),
    );
  }
}

/// Number styles for money.
extension RwNumberStyle on TextStyle {
  /// Every digit the same width, so amounts line up down a list and don't
  /// shift sideways as they change. Manrope ships these figures.
  TextStyle get tabular => copyWith(fontFeatures: RwType._tabularFigures);
}
