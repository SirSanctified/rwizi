import 'package:material_ui/material_ui.dart';

/// The tone of a status, so a component can colour it without knowing what it
/// means. The app maps its own types onto these (a transfer's status, the
/// identity check, the wallet state): an adapter at the edge of the UI package.
enum RwTone {
  /// Sand and ink. Nothing to do: "Not in wallet".
  neutral,

  /// Green. Done and safe: "Completed", "Verified".
  success,

  /// Blue. Still moving: "Processing", "In review".
  processing,

  /// Red. Stopped: "Failed".
  failed,

  /// Apricot. Waiting on the user: "Not started", "Rate locked".
  attention,
}

/// The colours one [RwTone] needs. [fill] is a solid shape such as a status dot
/// or a result badge, with [onFill] on top. [tint] is a soft background such as
/// a chip, with [onTint] text. Every pair passes 4.5:1 in both themes.
typedef RwToneColors = ({Color fill, Color onFill, Color tint, Color onTint});

/// Every colour Rwizi uses, by role, for one brightness.
///
/// The theme has three layers, each with one job:
///
/// 1. [RwTokens] (this file) holds the palette. Hex codes live here and
///    nowhere else.
/// 2. `RwTheme` translates the tokens into a Material [ColorScheme] and
///    component themes, so stock widgets (dialogs, text fields, snack bars)
///    match without per-screen styling.
/// 3. Components call [RwTokens.of] and never use a raw [Color].
///
/// It is a [ThemeExtension], so it travels inside [ThemeData], and when the
/// theme mode changes, Flutter animates every token from light to dark
/// through [lerp].
@immutable
class RwTokens extends ThemeExtension<RwTokens> {
  /// Creates a token set. The app uses [light] and [dark]; tests and the
  /// gallery can build others with [copyWith].
  const RwTokens({
    required this.background,
    required this.surface,
    required this.sandTint,
    required this.line,
    required this.outline,
    required this.ink,
    required this.inkMuted,
    required this.onInk,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.primaryTint,
    required this.accent,
    required this.onAccent,
    required this.accentTint,
    required this.accentInk,
    required this.card,
    required this.onCard,
    required this.cardMuted,
    required this.cardFrozen,
    required this.success,
    required this.successTint,
    required this.successInk,
    required this.processing,
    required this.processingTint,
    required this.processingInk,
    required this.failed,
    required this.failedTint,
    required this.failedInk,
    required this.disabledFill,
    required this.disabledInk,
    required this.skeleton,
    required this.skeletonBase,
    required this.switchOff,
  });

  /// The light theme.
  static const light = RwTokens(
    // Surfaces and edges
    background: Color(0xFFF4F1EA),
    surface: Color(0xFFFFFFFF),
    sandTint: Color(0xFFECE7DC),
    line: Color(0xFFE3DDD0),
    outline: Color(0xFF768381),
    // Text
    ink: Color(0xFF10201F),
    inkMuted: Color(0xFF5A6B69),
    onInk: Color(0xFFFFFFFF),
    // Brand
    primary: Color(0xFF0D5C57),
    primaryPressed: Color(0xFF09443F),
    onPrimary: Color(0xFFFFFFFF),
    primaryTint: Color(0xFFD5ECE7),
    accent: Color(0xFFF29F58),
    onAccent: Color(0xFF10201F),
    accentTint: Color(0xFFF8E2CC),
    accentInk: Color(0xFF6B3F14),
    // The Rwizi card
    card: Color(0xFF0B4A46),
    onCard: Color(0xFFFFFFFF),
    cardMuted: Color(0xFFBFE3DC),
    cardFrozen: Color(0xFF4E5C5A),
    // Status
    success: Color(0xFF1A7F52),
    successTint: Color(0xFFDFF2E8),
    successInk: Color(0xFF14633F),
    processing: Color(0xFF2E6BD6),
    processingTint: Color(0xFFE1EAFB),
    processingInk: Color(0xFF1F4FA8),
    failed: Color(0xFFC43D35),
    failedTint: Color(0xFFFBE3E1),
    failedInk: Color(0xFFA3302A),
    // States
    disabledFill: Color(0xFFE6E0D3),
    disabledInk: Color(0xFF7C8987),
    skeleton: Color(0xFFE4DDCF),
    skeletonBase: Color(0xFFEFEAE1),
    switchOff: Color(0xFFC9C1B2),
  );

  /// The dark theme.
  static const dark = RwTokens(
    // Surfaces and edges
    background: Color(0xFF0B1312),
    surface: Color(0xFF121C1B),
    sandTint: Color(0xFF1A2726),
    line: Color(0xFF253432),
    outline: Color(0xFF667875),
    // Text
    ink: Color(0xFFE7EFED),
    inkMuted: Color(0xFF97AAA7),
    onInk: Color(0xFF0B1312),
    // Brand
    primary: Color(0xFF5FC7B6),
    primaryPressed: Color(0xFF7FD6C8),
    onPrimary: Color(0xFF04211E),
    primaryTint: Color(0xFF173F3B),
    accent: Color(0xFFF5AE6E),
    onAccent: Color(0xFF04211E),
    accentTint: Color(0xFF3A2A1C),
    accentInk: Color(0xFFF5AE6E),
    // The Rwizi card
    card: Color(0xFF123F3B),
    onCard: Color(0xFFFFFFFF),
    cardMuted: Color(0xFFA9D6CE),
    cardFrozen: Color(0xFF3A4746),
    // Status
    success: Color(0xFF4CC98A),
    successTint: Color(0xFF12352A),
    successInk: Color(0xFF6FDDA4),
    processing: Color(0xFF7AA7FF),
    processingTint: Color(0xFF172A4D),
    processingInk: Color(0xFF9DBEFF),
    failed: Color(0xFFFF8A7F),
    failedTint: Color(0xFF3D1A17),
    failedInk: Color(0xFFFF9B92),
    // States
    disabledFill: Color(0xFF1F2B2A),
    disabledInk: Color(0xFF6F8280),
    skeleton: Color(0xFF22302E),
    skeletonBase: Color(0xFF182322),
    switchOff: Color(0xFF3A4B49),
  );

  /// The tokens of the nearest [Theme].
  ///
  /// Throws in debug builds if the theme wasn't built by `RwTheme`, which
  /// catches a missing theme in widget tests straight away.
  static RwTokens of(BuildContext context) {
    final RwTokens? tokens = Theme.of(context).extension<RwTokens>();
    assert(
      tokens != null,
      'No RwTokens in this Theme. Build ThemeData with RwTheme.light() or RwTheme.dark().',
    );
    return tokens!;
  }

  // Surfaces and edges

  /// The screen behind everything. Material calls this role `surface`.
  final Color background;

  /// Cards, sheets, dialogs, the tab bar and text fields.
  final Color surface;

  /// Sunken areas: keypad keys and neutral chips.
  final Color sandTint;

  /// Dividers and card edges. Decoration only: too faint to mark where a
  /// control is.
  final Color line;

  /// The edge of a control that has nothing else to show where it is, such
  /// as an empty text field. At least 3:1 against background, surface and
  /// sand (WCAG 1.4.11). Not in the first designs, which used [line] here.
  final Color outline;

  // Text

  /// Body text and icons.
  final Color ink;

  /// Secondary text, hints and unselected tabs. Still 4.5:1 on every
  /// surface it sits on.
  final Color inkMuted;

  /// Text on an ink fill: the phone-wallet button and snack bars.
  final Color onInk;

  // Brand

  /// River teal: the main action, focus, selection and links.
  final Color primary;

  /// The [primary] fill while it is pressed.
  final Color primaryPressed;

  /// Text and icons on [primary], and on the other saturated fills too
  /// (see [onSuccess], [onProcessing] and [onFailed]).
  final Color onPrimary;

  /// Selected backgrounds: the tab indicator, a chosen option.
  final Color primaryTint;

  /// Apricot: the river lines, the liveness progress pill, the notification
  /// dot. Never text, and never the only sign of anything.
  final Color accent;

  /// Text on an [accent] fill.
  final Color onAccent;

  /// Chips that wait on the user: "Not started", "Rate locked".
  final Color accentTint;

  /// Text and icons on [accentTint].
  final Color accentInk;

  // The Rwizi card

  /// The Rwizi card.
  final Color card;

  /// Text on the card, white in both themes.
  final Color onCard;

  /// Secondary text on the card and on the frozen card.
  final Color cardMuted;

  /// The card while frozen. Darker in light mode than the first designs
  /// (#5B6967), where [cardMuted] text only reached 4.16:1.
  final Color cardFrozen;

  // Status

  /// Success fills and icons. For text, use [successInk]: on the light
  /// background, this green is 4.43:1, under the 4.5:1 text minimum.
  final Color success;

  /// Background of success chips: "Completed", "Verified", "In wallet".
  final Color successTint;

  /// Success text, on [successTint] or on any background.
  final Color successInk;

  /// Processing fills and icons.
  final Color processing;

  /// Background of processing chips and the identity banner.
  final Color processingTint;

  /// Processing text, on [processingTint] or on any background.
  final Color processingInk;

  /// Error borders, error icons and failure fills.
  final Color failed;

  /// Background of failed chips and code boxes in error.
  final Color failedTint;

  /// Error text, on [failedTint] or on any background.
  final Color failedInk;

  // States

  /// Disabled controls. WCAG exempts inactive controls from contrast
  /// minimums, so these stay quiet on purpose.
  final Color disabledFill;

  /// Text and icons on disabled controls.
  final Color disabledInk;

  /// Loading placeholder bars.
  final Color skeleton;

  /// The card a loading placeholder sits on.
  final Color skeletonBase;

  /// The track of a switch that is off.
  final Color switchOff;

  // Derived tokens: getters, not fields, because they always equal another
  // token. Every saturated fill takes the same "on" colour as primary: white
  // in light mode, deep teal in dark mode.

  /// Text and icons on [success].
  Color get onSuccess => onPrimary;

  /// Text and icons on [processing].
  Color get onProcessing => onPrimary;

  /// Text and icons on [failed].
  Color get onFailed => onPrimary;

  /// The colours for one status tone, for example
  /// `RwTokens.of(context).tone(RwTone.success)`.
  RwToneColors tone(RwTone which) => switch (which) {
    RwTone.neutral => (
      fill: inkMuted,
      onFill: onInk,
      tint: sandTint,
      onTint: ink,
    ),
    RwTone.success => (
      fill: success,
      onFill: onSuccess,
      tint: successTint,
      onTint: successInk,
    ),
    RwTone.processing => (
      fill: processing,
      onFill: onProcessing,
      tint: processingTint,
      onTint: processingInk,
    ),
    RwTone.failed => (
      fill: failed,
      onFill: onFailed,
      tint: failedTint,
      onTint: failedInk,
    ),
    RwTone.attention => (
      fill: accent,
      onFill: onAccent,
      tint: accentTint,
      onTint: accentInk,
    ),
  };

  @override
  RwTokens copyWith({
    Color? background,
    Color? surface,
    Color? sandTint,
    Color? line,
    Color? outline,
    Color? ink,
    Color? inkMuted,
    Color? onInk,
    Color? primary,
    Color? primaryPressed,
    Color? onPrimary,
    Color? primaryTint,
    Color? accent,
    Color? onAccent,
    Color? accentTint,
    Color? accentInk,
    Color? card,
    Color? onCard,
    Color? cardMuted,
    Color? cardFrozen,
    Color? success,
    Color? successTint,
    Color? successInk,
    Color? processing,
    Color? processingTint,
    Color? processingInk,
    Color? failed,
    Color? failedTint,
    Color? failedInk,
    Color? disabledFill,
    Color? disabledInk,
    Color? skeleton,
    Color? skeletonBase,
    Color? switchOff,
  }) {
    return RwTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      sandTint: sandTint ?? this.sandTint,
      line: line ?? this.line,
      outline: outline ?? this.outline,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      onInk: onInk ?? this.onInk,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryTint: primaryTint ?? this.primaryTint,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentTint: accentTint ?? this.accentTint,
      accentInk: accentInk ?? this.accentInk,
      card: card ?? this.card,
      onCard: onCard ?? this.onCard,
      cardMuted: cardMuted ?? this.cardMuted,
      cardFrozen: cardFrozen ?? this.cardFrozen,
      success: success ?? this.success,
      successTint: successTint ?? this.successTint,
      successInk: successInk ?? this.successInk,
      processing: processing ?? this.processing,
      processingTint: processingTint ?? this.processingTint,
      processingInk: processingInk ?? this.processingInk,
      failed: failed ?? this.failed,
      failedTint: failedTint ?? this.failedTint,
      failedInk: failedInk ?? this.failedInk,
      disabledFill: disabledFill ?? this.disabledFill,
      disabledInk: disabledInk ?? this.disabledInk,
      skeleton: skeleton ?? this.skeleton,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      switchOff: switchOff ?? this.switchOff,
    );
  }

  /// Blends two token sets. [ThemeData.lerp] calls this while the theme
  /// animates, so a mode change fades instead of snapping.
  @override
  RwTokens lerp(RwTokens? other, double t) {
    if (other is! RwTokens) {
      return this;
    }
    return RwTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sandTint: Color.lerp(sandTint, other.sandTint, t)!,
      line: Color.lerp(line, other.line, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      card: Color.lerp(card, other.card, t)!,
      onCard: Color.lerp(onCard, other.onCard, t)!,
      cardMuted: Color.lerp(cardMuted, other.cardMuted, t)!,
      cardFrozen: Color.lerp(cardFrozen, other.cardFrozen, t)!,
      success: Color.lerp(success, other.success, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      successInk: Color.lerp(successInk, other.successInk, t)!,
      processing: Color.lerp(processing, other.processing, t)!,
      processingTint: Color.lerp(processingTint, other.processingTint, t)!,
      processingInk: Color.lerp(processingInk, other.processingInk, t)!,
      failed: Color.lerp(failed, other.failed, t)!,
      failedTint: Color.lerp(failedTint, other.failedTint, t)!,
      failedInk: Color.lerp(failedInk, other.failedInk, t)!,
      disabledFill: Color.lerp(disabledFill, other.disabledFill, t)!,
      disabledInk: Color.lerp(disabledInk, other.disabledInk, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      switchOff: Color.lerp(switchOff, other.switchOff, t)!,
    );
  }
}
