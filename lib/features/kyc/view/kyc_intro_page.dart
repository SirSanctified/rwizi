import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../kyc/kyc_flow.dart';
import '../../kyc/view/kyc_step_placeholders.dart';
import '../../onboarding/widgets/onboarding_header.dart';
import '../../../utils.dart';

/// Step 4 of 4. A placeholder so the flow runs end to end; the identity
/// check (documents, camera, liveness) gets built here next.
class KycIntroPage extends StatelessWidget {
  const KycIntroPage({super.key, this.entry = KycEntry.onboarding});

  final KycEntry? entry;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final bool showLabel = entry != null && entry == KycEntry.onboarding;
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const OnboardingHeader(step: 4, showBack: false),
                      const SizedBox(height: RwSpace.lg),
                      AspectRatio(
                        aspectRatio: 342 / 112,
                        child: Image.asset(
                          themedAsset(context, 'kyc_intro.png'),
                          excludeFromSemantics: true,
                          fit: BoxFit.contain,
                        ),
                      ),
                      SizedBox(height: RwSpace.lg),
                      if (showLabel) const OnboardingStepLabel(step: 4),
                      if (showLabel) const SizedBox(height: RwSpace.xs),
                      Semantics(
                        header: true,
                        child: Text(
                          'Verify your identity',
                          style: RwType.headline.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: RwSpace.xs),
                      Text(
                        'We need to confirm it\'s really you before your first transfer. It takes about two minutes.',
                        style: RwType.body.copyWith(color: t.inkMuted),
                      ),
                      const SizedBox(height: RwSpace.lg),
                      _StepsCard(),
                      const SizedBox(height: RwSpace.lg),
                      _SecurityNote(),
                      Spacer(),
                      const SizedBox(height: RwSpace.lg),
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

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  static const _steps = <(String, String)>[
    (
      'Choose your document',
      'Passport, national ID card or UK driving licence. Take photos or upload a file.',
    ),
    (
      'Do a liveness check',
      'Follow five short prompts so we know it’s really you.',
    ),
    ('We review it', 'Usually within an hour. We’ll let you know.'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.xl)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RwSpace.md,
          vertical: RwSpace.xxs,
        ),
        child: Column(
          children: [
            for (final (i, (title, body)) in _steps.indexed) ...[
              if (i > 0) const Divider(),
              _NumberedRow(number: i + 1, title: title, body: body),
            ],
          ],
        ),
      ),
    );
  }
}

class _NumberedRow extends StatelessWidget {
  const _NumberedRow({
    required this.number,
    required this.title,
    required this.body,
  });

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    // One semantics node: read as "1, Choose your document, Passport…"
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RwSpace.sm,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.primaryTint,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 28,
                child: Center(
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Text(
                      '$number',
                      style: RwType.label.copyWith(
                        fontWeight: FontWeight.w800,
                        color: t.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RwSpace.xxs,
                children: [
                  Text(
                    title,
                    style: RwType.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    body,
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w500,
                      color: t.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: RwSpace.md,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.lock_outline,
            size: 18,
            color: RwTokens.of(context).primary,
          ),
        ),
        Expanded(
          child: Text(
            'Photos are encrypted on this phone and deleted once you submit or cancel.',
            style: RwType.caption.copyWith(
              color: RwTokens.of(context).inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: RwSpace.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const KycDocTypePage()),
            );
          },
          child: Text('Start'),
        ),
        TextButton(
          onPressed: () => leaveKycFlow(context, KycOutcome.cancelled),
          child: Text('Do this later'),
        ),
      ],
    );
  }
}
