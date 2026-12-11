import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rw_ui/rw_ui.dart';

/// Text pairs: foreground, background and where the pair appears. WCAG 2.2
/// 1.4.3 asks for 4.5:1.
List<(String, Color, Color)> _textPairs(RwTokens t) => <(String, Color, Color)>[
  ('ink on background', t.ink, t.background),
  ('ink on surface', t.ink, t.surface),
  ('ink on sand', t.ink, t.sandTint),
  ('ink on primary tint', t.ink, t.primaryTint),
  ('muted ink on background', t.inkMuted, t.background),
  ('muted ink on surface', t.inkMuted, t.surface),
  ('muted ink on sand', t.inkMuted, t.sandTint),
  ('muted ink on primary tint', t.inkMuted, t.primaryTint),
  ('primary links on background', t.primary, t.background),
  ('primary links on surface', t.primary, t.surface),
  ('primary on sand (keypad Face ID key)', t.primary, t.sandTint),
  ('button label on primary', t.onPrimary, t.primary),
  ('button label on pressed primary', t.onPrimary, t.primaryPressed),
  ('wallet button and snack bar text', t.onInk, t.ink),
  ('neutral badge', t.onInk, t.inkMuted),
  ('text on apricot', t.onAccent, t.accent),
  ('attention chip', t.accentInk, t.accentTint),
  ('attention text on background', t.accentInk, t.background),
  ('card text', t.onCard, t.card),
  ('card text, frozen', t.onCard, t.cardFrozen),
  ('card secondary text', t.cardMuted, t.card),
  ('card secondary text, frozen', t.cardMuted, t.cardFrozen),
  ('success badge', t.onSuccess, t.success),
  ('success chip', t.successInk, t.successTint),
  ('success text on background', t.successInk, t.background),
  ('success text on surface', t.successInk, t.surface),
  ('processing badge', t.onProcessing, t.processing),
  ('processing chip', t.processingInk, t.processingTint),
  ('processing text on background', t.processingInk, t.background),
  ('processing text on surface', t.processingInk, t.surface),
  ('failed badge', t.onFailed, t.failed),
  ('failed chip and code box', t.failedInk, t.failedTint),
  ('error text on background', t.failedInk, t.background),
  ('error text on surface', t.failedInk, t.surface),
  ("Material's fallback error text on background", t.failed, t.background),
  ("Material's fallback error text on surface", t.failed, t.surface),
];

/// Parts of controls you must see to use them. WCAG 2.2 1.4.11 asks for 3:1.
List<(String, Color, Color)> _controlPairs(RwTokens t) =>
    <(String, Color, Color)>[
      ('text field edge on background', t.outline, t.background),
      ('text field edge on surface', t.outline, t.surface),
      ('text field edge on sand', t.outline, t.sandTint),
      ('focused edge and buttons on background', t.primary, t.background),
      ('focused edge and buttons on surface', t.primary, t.surface),
      ('error edge on background', t.failed, t.background),
      ('error edge on surface', t.failed, t.surface),
      ('success icon on background', t.success, t.background),
      ('success icon on surface', t.success, t.surface),
      ('processing icon on background', t.processing, t.background),
      ('processing icon on surface', t.processing, t.surface),
      ('off switch thumb on its track', t.inkMuted, t.switchOff),
      ('selected tab icon on its indicator', t.primary, t.primaryTint),
    ];

// Not checked, on purpose:
// - line: decoration only, never the edge you need to find a control.
// - accent: river lines and dots, never text and never the only signal.
// - disabled colours: WCAG exempts inactive controls.
// - skeleton colours: placeholders that carry no information.

void main() {
  for (final (String mode, RwTokens tokens) in <(String, RwTokens)>[
    ('light', RwTokens.light),
    ('dark', RwTokens.dark),
  ]) {
    group('$mode contrast', () {
      for (final (String pair, Color fg, Color bg) in _textPairs(tokens)) {
        test('$pair is at least 4.5:1', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
      for (final (String pair, Color fg, Color bg) in _controlPairs(tokens)) {
        test('$pair is at least 3:1', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(3.0));
        });
      }
    });
  }

  group('contrastRatio', () {
    test('matches the WCAG extremes', () {
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        contrastRatio(const Color(0xFF777777), const Color(0xFF777777)),
        1,
      );
    });

    test('ignores argument order', () {
      expect(
        contrastRatio(RwTokens.light.ink, RwTokens.light.background),
        contrastRatio(RwTokens.light.background, RwTokens.light.ink),
      );
    });
  });

  group('RwTokens', () {
    test('lerp starts at one set and ends at the other', () {
      final RwTokens start = RwTokens.light.lerp(RwTokens.dark, 0);
      final RwTokens end = RwTokens.light.lerp(RwTokens.dark, 1);
      expect(start.primary, RwTokens.light.primary);
      expect(end.primary, RwTokens.dark.primary);
      expect(end.switchOff, RwTokens.dark.switchOff);
    });

    test('lerp with nothing to blend with keeps its own values', () {
      expect(RwTokens.light.lerp(null, 0.5), same(RwTokens.light));
    });

    test('copyWith changes only what it is given', () {
      const Color red = Color(0xFFFF0000);
      final RwTokens changed = RwTokens.light.copyWith(primary: red);
      expect(changed.primary, red);
      expect(changed.ink, RwTokens.light.ink);
    });

    test('every tone has readable text on its fill and its tint', () {
      for (final RwTokens tokens in <RwTokens>[RwTokens.light, RwTokens.dark]) {
        for (final RwTone tone in RwTone.values) {
          final RwToneColors colors = tokens.tone(tone);
          expect(
            contrastRatio(colors.onFill, colors.fill),
            greaterThanOrEqualTo(4.5),
            reason: '$tone fill',
          );
          expect(
            contrastRatio(colors.onTint, colors.tint),
            greaterThanOrEqualTo(4.5),
            reason: '$tone tint',
          );
        }
      }
    });

    testWidgets('of(context) reads the tokens from the theme', (
      WidgetTester tester,
    ) async {
      late RwTokens found;
      await tester.pumpWidget(
        MaterialApp(
          theme: RwTheme.light(),
          darkTheme: RwTheme.dark(),
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (BuildContext context) {
              found = RwTokens.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(found.background, RwTokens.dark.background);
    });
  });

  group('RwTheme', () {
    test('the ColorScheme comes from the tokens', () {
      final ThemeData theme = RwTheme.dark();
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, RwTokens.dark.primary);
      expect(theme.colorScheme.surface, RwTokens.dark.background);
      expect(theme.colorScheme.surfaceContainerLow, RwTokens.dark.surface);
      expect(theme.scaffoldBackgroundColor, RwTokens.dark.background);
      expect(theme.extension<RwTokens>(), same(RwTokens.dark));
    });

    test('type uses Manrope with no inherited letter spacing', () {
      final TextTheme text = RwTheme.light().textTheme;
      expect(text.bodyMedium!.fontFamily, RwType.fontFamily);
      expect(text.bodyMedium!.letterSpacing, 0);
      expect(text.displayLarge!.fontSize, 40);
    });

    test('iPhone gets no ripple; Android keeps Flutter\'s default', () {
      expect(
        RwTheme.light(platform: TargetPlatform.iOS).splashFactory,
        same(NoSplash.splashFactory),
      );
      expect(
        RwTheme.light(platform: TargetPlatform.android).splashFactory,
        isNot(same(NoSplash.splashFactory)),
      );
    });
  });
}
