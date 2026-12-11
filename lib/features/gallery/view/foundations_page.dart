import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../app/settings_cubit.dart';

/// Palette, type and themed controls on one scrolling page: the first page
/// of the component gallery.
///
/// Switch the theme at the top to check both modes. To check large text, set
/// the phone's font size to the maximum and come back: every tile should grow
/// taller, and nothing should be cut off.
class FoundationsPage extends StatelessWidget {
  const FoundationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foundations')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          RwSpace.screen,
          RwSpace.xs,
          RwSpace.screen,
          RwSpace.xxl,
        ),
        children: const <Widget>[
          _SectionTitle('Theme'),
          _ThemeModePicker(),
          _DeviceFacts(),
          _SectionTitle('Colour, with the contrast of its text'),
          _Swatches(),
          _SectionTitle('Status: colour plus a word'),
          _ToneChips(),
          _SectionTitle('Type'),
          _TypeScale(),
          _TabularDemo(),
          _SectionTitle('Controls'),
          _Controls(),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: RwSpace.lg, bottom: RwSpace.sm),
      // Marked as a heading so screen readers can jump between sections.
      child: Semantics(header: true, child: Text(text, style: RwType.title)),
    );
  }
}

/// System, Light or Dark, saved through SettingsCubit. Profile will use
/// the same cubit call.
class _ThemeModePicker extends StatelessWidget {
  const _ThemeModePicker();

  @override
  Widget build(BuildContext context) {
    // select rebuilds this widget only when the theme mode changes.
    final ThemeMode mode = context.select(
      (SettingsCubit cubit) => cubit.state.themeMode,
    );
    return SegmentedButton<ThemeMode>(
      segments: const <ButtonSegment<ThemeMode>>[
        ButtonSegment<ThemeMode>(
          value: ThemeMode.system,
          label: Text('System'),
        ),
        ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text('Light')),
        ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text('Dark')),
      ],
      selected: <ThemeMode>{mode},
      showSelectedIcon: false,
      onSelectionChanged: (Set<ThemeMode> selection) {
        context.read<SettingsCubit>().setThemeMode(selection.single);
      },
    );
  }
}

/// What the theme is reacting to right now, for checking by eye.
class _DeviceFacts extends StatelessWidget {
  const _DeviceFacts();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int textPercent = MediaQuery.textScalerOf(context).scale(100).round();
    final String facts = <String>[
      theme.platform.name,
      '${theme.brightness.name} theme',
      'text $textPercent%',
      '${RwWindowSize.of(context).name} window',
      if (MediaQuery.disableAnimationsOf(context)) 'reduced motion',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: RwSpace.xs),
      child: Text(
        facts,
        style: RwType.caption.copyWith(color: RwTokens.of(context).inkMuted),
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches();

  @override
  Widget build(BuildContext context) {
    final RwTokens t = RwTokens.of(context);
    // Each fill with the colour meant to sit on it. The tile prints the
    // contrast ratio of that pair, measured live in the current theme.
    final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
      ('Background', t.background, t.ink),
      ('Surface', t.surface, t.ink),
      ('Sand', t.sandTint, t.ink),
      ('Ink', t.ink, t.onInk),
      ('Ink muted', t.inkMuted, t.onInk),
      ('Primary', t.primary, t.onPrimary),
      ('Primary tint', t.primaryTint, t.primary),
      ('Accent', t.accent, t.onAccent),
      ('Card', t.card, t.onCard),
      ('Card, frozen', t.cardFrozen, t.cardMuted),
      ('Success', t.success, t.onSuccess),
      ('Processing', t.processing, t.onProcessing),
      ('Failed', t.failed, t.onFailed),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Two columns on a phone and more on a tablet. Tiles have no fixed
        // height, so large text makes them taller instead of clipping.
        final int columns = (constraints.maxWidth / 160)
            .floor()
            .clamp(2, 6)
            .toInt();
        // Rounded down, so rounding can't push the last tile onto a new row.
        final double width =
            ((constraints.maxWidth - RwSpace.xs * (columns - 1)) / columns)
                .floorToDouble();
        return Wrap(
          spacing: RwSpace.xs,
          runSpacing: RwSpace.xs,
          children: <Widget>[
            for (final (String name, Color fill, Color onFill) in pairs)
              SizedBox(
                width: width,
                child: _Swatch(name: name, fill: fill, onFill: onFill),
              ),
            SizedBox(
              width: width,
              child: _EdgeSwatch(name: 'Outline', edge: t.outline),
            ),
            SizedBox(
              width: width,
              child: _EdgeSwatch(name: 'Line', edge: t.line),
            ),
          ],
        );
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.name, required this.fill, required this.onFill});

  final String name;
  final Color fill;
  final Color onFill;

  @override
  Widget build(BuildContext context) {
    final TextStyle small = RwType.caption.copyWith(color: onFill).tabular;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.md)),
        border: Border.all(color: RwTokens.of(context).line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RwSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              name,
              style: RwType.label.copyWith(
                color: onFill,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: RwSpace.xxs),
            Text(_hex(fill), style: small),
            Text(
              '${contrastRatio(onFill, fill).toStringAsFixed(1)}:1',
              style: small,
            ),
          ],
        ),
      ),
    );
  }
}

/// An edge colour drawn as a border on the surface, with its 3:1 check.
class _EdgeSwatch extends StatelessWidget {
  const _EdgeSwatch({required this.name, required this.edge});

  final String name;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    final RwTokens t = RwTokens.of(context);
    final TextStyle small = RwType.caption.copyWith(color: t.inkMuted).tabular;
    final double ratio = contrastRatio(edge, t.surface);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.md)),
        border: Border.all(color: edge, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RwSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              name,
              style: RwType.label.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: RwSpace.xxs),
            Text(_hex(edge), style: small),
            Text('${ratio.toStringAsFixed(1)}:1 on surface', style: small),
          ],
        ),
      ),
    );
  }
}

String _hex(Color color) {
  final String rgb = (color.toARGB32() & 0xFFFFFF).toRadixString(16);
  return '#${rgb.padLeft(6, '0').toUpperCase()}';
}

class _ToneChips extends StatelessWidget {
  const _ToneChips();

  static const List<(String, RwTone)> _chips = <(String, RwTone)>[
    ('Completed', RwTone.success),
    ('Processing', RwTone.processing),
    ('Failed', RwTone.failed),
    ('Not started', RwTone.attention),
    ('Not in wallet', RwTone.neutral),
  ];

  @override
  Widget build(BuildContext context) {
    final RwTokens t = RwTokens.of(context);
    return Wrap(
      spacing: RwSpace.xs,
      runSpacing: RwSpace.xs,
      children: <Widget>[
        for (final (String label, RwTone tone) in _chips)
          _Chip(label: label, colors: t.tone(tone)),
      ],
    );
  }
}

/// A stand-in for RwStatusChip until the component exists.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.colors});

  final String label;
  final RwToneColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RwSpace.sm,
          vertical: RwSpace.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.fill,
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(dimension: 8),
            ),
            const SizedBox(width: RwSpace.xs),
            Text(
              label,
              style: RwType.caption.copyWith(
                color: colors.onTint,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeScale extends StatelessWidget {
  const _TypeScale();

  static const List<(String, TextStyle, String)> _rows =
      <(String, TextStyle, String)>[
        ('Display · 40 · 800', RwType.display, '£1,248.50'),
        ('Headline · 24 · 700', RwType.headline, 'Send money'),
        ('Title · 17 · 700', RwType.title, 'Recent activity'),
        (
          'Body · 15 · 500',
          RwType.body,
          'Tafadzwa gets \$253.68 within the hour.',
        ),
        ('Label · 13 · 600', RwType.label, 'Phone number'),
        ('Caption · 12 · 500', RwType.caption, 'Today, 09:12 · Mobile wallet'),
        ('Button · 15 · 800', RwType.button, 'Review transfer'),
      ];

  @override
  Widget build(BuildContext context) {
    final Color muted = RwTokens.of(context).inkMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (String spec, TextStyle style, String sample) in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: RwSpace.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(spec, style: RwType.caption.copyWith(color: muted)),
                Text(sample, style: style),
              ],
            ),
          ),
      ],
    );
  }
}

/// The same amounts with proportional and tabular figures. Only the tabular
/// column lines up, which is why every amount in the app uses it.
class _TabularDemo extends StatelessWidget {
  const _TabularDemo();

  static const List<String> _amounts = <String>[
    '£1,111.11',
    '£808.08',
    '£41.99',
  ];

  @override
  Widget build(BuildContext context) {
    final Color muted = RwTokens.of(context).inkMuted;
    final TextStyle amount = RwType.title.copyWith(fontWeight: FontWeight.w800);

    Widget column(String heading, TextStyle style) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              heading,
              textAlign: TextAlign.end,
              style: RwType.caption.copyWith(color: muted),
            ),
            for (final String value in _amounts) Text(value, style: style),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        column(
          'Proportional',
          amount.copyWith(
            fontFeatures: const <FontFeature>[
              FontFeature.proportionalFigures(),
            ],
          ),
        ),
        const SizedBox(width: RwSpace.lg),
        column('Tabular, for money', amount.tabular),
      ],
    );
  }
}

class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool _unlockWithFaceId = true;

  void _showSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Transfer details copied'),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton(onPressed: () {}, child: const Text('Review transfer')),
        const SizedBox(height: RwSpace.sm),
        OutlinedButton(
          onPressed: _showSnackBar,
          child: const Text('Copy details'),
        ),
        const SizedBox(height: RwSpace.sm),
        const FilledButton(onPressed: null, child: Text('Verify')),
        const SizedBox(height: RwSpace.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(onPressed: () {}, child: const Text('Get help')),
        ),
        const SizedBox(height: RwSpace.md),
        const TextField(
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            hintText: '+44 7700 900000',
            helperText: 'Your UK mobile number',
          ),
        ),
        const SizedBox(height: RwSpace.sm),
        const TextField(
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            hintText: '+44 7700 90',
            errorText: 'Enter a full UK mobile number',
          ),
        ),
        const SizedBox(height: RwSpace.sm),
        // One semantics node, so a screen reader announces the label and the
        // switch state together.
        MergeSemantics(
          child: Row(
            children: <Widget>[
              const Expanded(child: Text('Unlock with Face ID')),
              // Apple's switch on iPhone, Material's elsewhere.
              Switch.adaptive(
                value: _unlockWithFaceId,
                onChanged: (bool value) {
                  setState(() => _unlockWithFaceId = value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: RwSpace.md),
        const LinearProgressIndicator(value: 0.6),
      ],
    );
  }
}
