import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../onboarding/widgets/onboarding_header.dart';

/// Step 4 of 4. A placeholder so the flow runs end to end; the identity
/// check (documents, camera, liveness) gets built here next.
class KycIntroPage extends StatelessWidget {
  const KycIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      child: Scaffold(
        body: SafeArea(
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
                // No way back: the PIN is saved, so sign-up can't be undone
                // by pressing Back.
                const OnboardingHeader(step: 4, showBack: false),
                const SizedBox(height: RwSpace.lg),
                const OnboardingStepLabel(step: 4),
                const SizedBox(height: RwSpace.xs),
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
                  'Coming next: your ID, a selfie and a quick liveness check.',
                  style: RwType.body.copyWith(color: t.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
