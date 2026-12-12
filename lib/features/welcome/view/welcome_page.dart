import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:rw_ui/rw_ui.dart';
import 'package:rwizi/features/dashboard/view/home_page.dart';
import 'package:rwizi/features/otp/view/otp_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    RwSpace.lg,
                    RwSpace.sm,
                    RwSpace.lg,
                    RwSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: const [
                      _Brand(),
                      SizedBox(height: RwSpace.lg),
                      _Hero(),
                      SizedBox(height: RwSpace.lg),
                      _Pitch(),
                      Spacer(),
                      SizedBox(height: RwSpace.lg),
                      _Actions(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The light or dark version of an image from assets/images.
String _themedAsset(BuildContext context, String name) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? 'assets/images/dark_$name' : 'assets/images/$name';
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Image.asset(
        _themedAsset(context, 'logo.png'),
        height: 40,
        semanticLabel: 'Rwizi',
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Example: £150 sent from Leicester arrives as \$190.26 in Mutare.',
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: AspectRatio(
          aspectRatio: 342 / 270,
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  _themedAsset(context, 'welcome_river.png'),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              const PositionedDirectional(
                top: 0,
                start: 0,
                child: _AmountCard(
                  label: 'From Leicester, UK',
                  amount: '£150.00',
                ),
              ),
              const PositionedDirectional(
                bottom: 0,
                end: 0,
                child: _AmountCard(
                  label: 'To Mutare, Zimbabwe',
                  amount: '\$190.26',
                  arrived: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.label,
    required this.amount,
    this.arrived = false,
  });

  final String label;
  final String amount;
  final bool arrived;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.lg)),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RwSpace.md,
          vertical: RwSpace.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RwSpace.xxs,
          children: [
            Text(
              label.toUpperCase(),
              style: RwType.caption.copyWith(
                color: t.inkMuted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: RwSpace.xs,
              children: [
                Text(
                  amount,
                  style: RwType.headline
                      .copyWith(
                        fontWeight: FontWeight.w800,
                        color: arrived ? t.primary : t.ink,
                      )
                      .tabular,
                ),
                if (arrived) const _ArrivedChip(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrivedChip extends StatelessWidget {
  const _ArrivedChip();

  @override
  Widget build(BuildContext context) {
    final c = RwTokens.of(context).tone(RwTone.success);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RwSpace.xs,
          vertical: RwSpace.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: RwSpace.xxs,
          children: [
            Icon(Icons.check_rounded, size: 12, color: c.onTint),
            Text(
              'Arrived',
              style: RwType.caption.copyWith(
                color: c.onTint,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pitch extends StatelessWidget {
  const _Pitch();

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Money that flows home.',
            style: RwType.display.copyWith(fontSize: 34),
          ),
        ),
        const SizedBox(height: RwSpace.sm),
        Text(
          'Send pounds from the UK. Family in Zimbabwe gets US dollars '
          'by mobile wallet, bank or cash pickup.',
          style: RwType.body.copyWith(
            fontSize: 16,
            height: 1.5,
            color: t.inkMuted,
          ),
        ),
        const SizedBox(height: RwSpace.md),
        const Wrap(
          spacing: RwSpace.xs,
          runSpacing: RwSpace.xs,
          children: [
            _Fact('£1.99 flat fee'),
            _Fact('Rate shown before you pay'),
          ],
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.sandTint,
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RwSpace.sm,
          vertical: RwSpace.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: RwSpace.xxs,
          children: [
            Icon(Icons.check_rounded, size: 14, color: t.primary),
            Flexible(
              child: Text(
                text,
                style: RwType.label.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RwSpace.sm,
      children: [
        FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => const OtpPage(),
              ),
            );
          },
          child: const Text('Get started'),
        ),
        OutlinedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => const Dashboard(),
              ),
            );
          }, // TODO: sign in
          child: const Text('I already have an account'),
        ),
      ],
    );
  }
}
