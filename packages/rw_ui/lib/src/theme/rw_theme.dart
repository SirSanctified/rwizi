import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'rw_metrics.dart';
import 'rw_tokens.dart';
import 'rw_type.dart';

/// Builds Rwizi's [ThemeData] for each brightness from [RwTokens].
///
/// ```dart
/// MaterialApp(
///   theme: RwTheme.light(),
///   darkTheme: RwTheme.dark(),
///   themeMode: themeMode, // System, Light or Dark, from SettingsCubit
/// )
/// ```
///
/// Two jobs happen here:
///
/// 1. The tokens are translated into a [ColorScheme], so Material's own
///    widgets (dialogs, snack bars, date pickers, text selection) use Rwizi's
///    colours without any per-screen styling.
/// 2. Component themes set the shapes, sizes and states from the designs,
///    for the Material widgets the app uses.
abstract final class RwTheme {
  /// The light theme. Pass [platform] only in tests.
  static ThemeData light({TargetPlatform? platform}) =>
      _build(RwTokens.light, RwTokens.dark, Brightness.light, platform);

  /// The dark theme. Pass [platform] only in tests.
  static ThemeData dark({TargetPlatform? platform}) =>
      _build(RwTokens.dark, RwTokens.light, Brightness.dark, platform);

  static ThemeData _build(
    RwTokens t,
    RwTokens opposite,
    Brightness brightness,
    TargetPlatform? platform,
  ) {
    final TargetPlatform resolvedPlatform = platform ?? defaultTargetPlatform;
    final bool isApple =
        resolvedPlatform == TargetPlatform.iOS ||
        resolvedPlatform == TargetPlatform.macOS;

    return ThemeData(
      colorScheme: _colorScheme(t, opposite, brightness),
      platform: platform,
      fontFamily: RwType.fontFamily,
      textTheme: RwType.textTheme(t),
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      dividerColor: t.line,
      // Platform detection: on iPhone a press shows a highlight, not
      // Android's ripple. Null keeps Flutter's default everywhere else.
      splashFactory: isApple ? NoSplash.splashFactory : null,
      // The tokens ride along inside ThemeData, so RwTokens.of(context)
      // works anywhere below MaterialApp.
      extensions: <ThemeExtension<dynamic>>[t],
      appBarTheme: _appBar(t, brightness),
      navigationBarTheme: _navigationBar(t),
      navigationRailTheme: _navigationRail(t),
      filledButtonTheme: FilledButtonThemeData(style: _filledButton(t)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outlinedButton(t)),
      textButtonTheme: TextButtonThemeData(style: _textButton(t)),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: _segmentedButton(t),
      ),
      inputDecorationTheme: _inputDecoration(t),
      switchTheme: _switch(t),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(RwRadius.xl)),
          side: BorderSide(color: t.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: RwType.title.copyWith(color: t.ink),
        contentTextStyle: RwType.body.copyWith(color: t.ink),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(RwRadius.xxl)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        modalBackgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: t.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(RwRadius.xxl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.ink,
        contentTextStyle: RwType.body.copyWith(color: t.onInk),
        // The bar is ink-coloured, so its action uses the other theme's
        // teal: the one that reads on ink (8.3:1 light, 6.7:1 dark).
        actionTextColor: opposite.primary,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(RwRadius.md)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.primary,
        linearTrackColor: t.primaryTint,
        // The circle behind the pull-to-refresh spinner.
        refreshBackgroundColor: t.surface,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.primary,
        selectionColor: t.primary.withValues(alpha: 0.24),
        selectionHandleColor: t.primary,
      ),
    );
  }

  /// Maps Rwizi's roles onto Material's.
  ///
  /// Built role by role instead of with ColorScheme.fromSeed: fromSeed
  /// generates its own tones from one colour, so the exact teal, and the
  /// contrast measured for it, wouldn't survive.
  static ColorScheme _colorScheme(
    RwTokens t,
    RwTokens opposite,
    Brightness brightness,
  ) {
    return ColorScheme(
      brightness: brightness,
      primary: t.primary,
      onPrimary: t.onPrimary,
      primaryContainer: t.primaryTint,
      onPrimaryContainer: t.primary,
      // Material uses the secondary roles for selected and tonal states: the
      // tab indicator, segmented buttons, progress tracks. Rwizi shows those
      // in teal tint, so secondary repeats the teal.
      secondary: t.primary,
      onSecondary: t.onPrimary,
      secondaryContainer: t.primaryTint,
      onSecondaryContainer: t.primary,
      // Tertiary is Material's contrasting accent, which is apricot's job.
      tertiary: t.accent,
      onTertiary: t.onAccent,
      tertiaryContainer: t.accentTint,
      onTertiaryContainer: t.accentInk,
      error: t.failed,
      onError: t.onFailed,
      errorContainer: t.failedTint,
      onErrorContainer: t.failedInk,
      // Naming trap: Material's "surface" is the screen itself, which Rwizi
      // calls background. Rwizi's white "surface" is a card, which Material
      // calls a surface container.
      surface: t.background,
      onSurface: t.ink,
      onSurfaceVariant: t.inkMuted,
      // Cards, sheets, dialogs and the tab bar read these four.
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.surface,
      surfaceContainer: t.surface,
      surfaceContainerHigh: t.surface,
      // Filled fields and the off switch track read this one.
      surfaceContainerHighest: t.sandTint,
      outline: t.outline,
      outlineVariant: t.line,
      inverseSurface: t.ink,
      onInverseSurface: t.onInk,
      inversePrimary: opposite.primary,
      shadow: Colors.black,
      scrim: Colors.black,
      // No coloured tint on raised surfaces. Rwizi separates layers with
      // surface and line instead.
      surfaceTint: Colors.transparent,
    );
  }

  static AppBarThemeData _appBar(RwTokens t, Brightness brightness) {
    return AppBarThemeData(
      backgroundColor: t.background,
      foregroundColor: t.ink,
      elevation: 0,
      // Stays flat when content scrolls under it, as in the designs.
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: RwType.title.copyWith(color: t.ink),
      systemOverlayStyle: _systemBars(t, brightness),
    );
  }

  /// Status bar and navigation bar icons that read on the background.
  ///
  /// An AppBar applies this for you. A screen without one, such as Welcome
  /// or the camera, wraps its body in
  /// `AnnotatedRegion<SystemUiOverlayStyle>(value: Theme.of(context).appBarTheme.systemOverlayStyle!, ...)`.
  static SystemUiOverlayStyle _systemBars(RwTokens t, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    // Careful: SystemUiOverlayStyle.dark means dark icons, for a light
    // background, and .light means light icons.
    final SystemUiOverlayStyle base = isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return base.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: t.background,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  static NavigationBarThemeData _navigationBar(RwTokens t) {
    return NavigationBarThemeData(
      height: 80,
      backgroundColor: t.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.primaryTint,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        final bool selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? t.primary : t.inkMuted,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        final bool selected = states.contains(WidgetState.selected);
        // Weight changes with colour, so the selected tab doesn't rely on
        // colour alone.
        return RwType.caption.copyWith(
          color: selected ? t.primary : t.inkMuted,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        );
      }),
    );
  }

  static NavigationRailThemeData _navigationRail(RwTokens t) {
    return NavigationRailThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      useIndicator: true,
      indicatorColor: t.primaryTint,
      indicatorShape: const StadiumBorder(),
      selectedIconTheme: IconThemeData(size: 22, color: t.primary),
      unselectedIconTheme: IconThemeData(size: 22, color: t.inkMuted),
      selectedLabelTextStyle: RwType.caption.copyWith(
        color: t.primary,
        fontWeight: FontWeight.w800,
      ),
      unselectedLabelTextStyle: RwType.caption.copyWith(
        color: t.inkMuted,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static const WidgetStatePropertyAll<OutlinedBorder> _buttonShape =
      WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(RwRadius.lg)),
        ),
      );

  // A minimum, never a fixed height, so buttons grow with 200% text instead
  // of clipping their labels.
  static const WidgetStatePropertyAll<Size> _buttonMinSize =
      WidgetStatePropertyAll<Size>(Size(64, 52));

  static const WidgetStatePropertyAll<EdgeInsetsGeometry> _buttonPadding =
      WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: RwSpace.lg, vertical: RwSpace.sm),
      );

  /// The main action: "Review transfer", "Send".
  static ButtonStyle _filledButton(RwTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(RwType.button),
      minimumSize: _buttonMinSize,
      padding: _buttonPadding,
      shape: _buttonShape,
      elevation: const WidgetStatePropertyAll<double>(0),
      backgroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return t.disabledFill;
        if (states.contains(WidgetState.pressed)) return t.primaryPressed;
        return t.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled)
            ? t.disabledInk
            : t.onPrimary;
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        // The darker fill already shows the press; no extra ink on top.
        if (states.contains(WidgetState.pressed)) return Colors.transparent;
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return t.onPrimary.withValues(alpha: 0.12);
        }
        return null;
      }),
    );
  }

  /// The second action: "Track transfer".
  static ButtonStyle _outlinedButton(RwTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(RwType.button),
      minimumSize: _buttonMinSize,
      padding: _buttonPadding,
      shape: _buttonShape,
      backgroundColor: WidgetStatePropertyAll<Color>(t.surface),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled) ? t.disabledInk : t.ink;
      }),
      // Its label shows it is a button, so the edge can stay the soft line
      // from the designs. Keyboard focus swaps in a 2 dp teal edge.
      side: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: t.primary, width: 2);
        }
        return BorderSide(color: t.line, width: 1.5);
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return t.ink.withValues(alpha: 0.08);
        }
        if (states.contains(WidgetState.hovered)) {
          return t.ink.withValues(alpha: 0.04);
        }
        return null;
      }),
    );
  }

  /// Quiet actions: "Get help", "Copy details".
  static ButtonStyle _textButton(RwTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(RwType.button),
      // 48 dp: the smallest comfortable touch target.
      minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: RwSpace.sm),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(RwRadius.md)),
        ),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled)
            ? t.disabledInk
            : t.primary;
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return t.primary.withValues(alpha: 0.12);
        }
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return t.primary.withValues(alpha: 0.08);
        }
        return null;
      }),
    );
  }

  /// Material's SegmentedButton, used by the Foundations page. The app's
  /// own RwSegmentedControl comes later and reads the same tokens.
  static ButtonStyle _segmentedButton(RwTokens t) {
    return ButtonStyle(
      textStyle: WidgetStatePropertyAll<TextStyle>(
        RwType.label.copyWith(fontWeight: FontWeight.w800),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.selected) ? t.primary : t.surface;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return t.disabledInk;
        return states.contains(WidgetState.selected) ? t.onPrimary : t.ink;
      }),
      side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: t.outline)),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(RwRadius.md)),
        ),
      ),
    );
  }

  static InputDecorationThemeData _inputDecoration(RwTokens t) {
    OutlineInputBorder border(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.md)),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationThemeData(
      filled: true,
      fillColor: t.surface,
      // 13 + 22 (one line of 15 pt text) + 13: the 48 dp field from the
      // designs at 100% text. It grows with larger text.
      contentPadding: const EdgeInsets.symmetric(
        horizontal: RwSpace.md,
        vertical: 13,
      ),
      hintStyle: RwType.body.copyWith(color: t.inkMuted),
      labelStyle: RwType.label.copyWith(color: t.inkMuted),
      floatingLabelStyle: RwType.label.copyWith(color: t.primary),
      helperStyle: RwType.caption.copyWith(
        color: t.inkMuted,
        fontWeight: FontWeight.w600,
      ),
      errorStyle: RwType.caption.copyWith(
        color: t.failedInk,
        fontWeight: FontWeight.w700,
      ),
      // Helper and error text wrap at large text sizes instead of being cut.
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIconColor: t.inkMuted,
      suffixIconColor: t.inkMuted,
      // outline, not line: an empty field has no text to show where it is,
      // so its edge needs 3:1 against the screen (WCAG 1.4.11).
      border: border(t.outline, 1.5),
      enabledBorder: border(t.outline, 1.5),
      focusedBorder: border(t.primary, 2),
      errorBorder: border(t.failed, 2),
      focusedErrorBorder: border(t.failed, 2),
      disabledBorder: border(t.line, 1.5),
    );
  }

  /// Material's switch, used on Android. On iPhone, Switch.adaptive draws
  /// Apple's own switch, which takes the teal from the ColorScheme.
  static SwitchThemeData _switch(RwTokens t) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) return t.disabledInk;
        // Off: a muted thumb with 3:1 against the pale track, so the state
        // is visible. A white thumb there would be 1.8:1.
        return states.contains(WidgetState.selected) ? t.onPrimary : t.inkMuted;
      }),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) return t.disabledFill;
        return states.contains(WidgetState.selected) ? t.primary : t.switchOff;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        // The pale off track can't show its own edge, so it gets one.
        return states.contains(WidgetState.disabled) ? t.line : t.outline;
      }),
    );
  }
}
