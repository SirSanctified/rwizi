import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../create_pin/view/create_pin_page.dart';
import '../../onboarding/widgets/onboarding_header.dart';
import '../../onboarding/onboarding_intent.dart';
import '../bloc/otp_cubit.dart';
import '../bloc/otp_state.dart';

class OtpPage extends StatelessWidget {
  const OtpPage({super.key, required this.intent});

  final OnboardingIntent intent;
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OtpCubit(context.read<AuthRepository>()),
      child: _OtpView(intent: intent),
    );
  }
}

class _OtpView extends StatelessWidget {
  const _OtpView({required this.intent});

  final OnboardingIntent intent;

  @override
  Widget build(BuildContext context) {
    return BlocListener<OtpCubit, OtpState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == OtpStatus.verified,
      listener: (context, state) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => CreatePinPage(intent: intent),
          ),
        );
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
                      children: [
                        if (intent == OnboardingIntent.signUp)
                          const OnboardingHeader(step: 2),
                        const SizedBox(height: RwSpace.lg),
                        _CodeSection(intent: intent),
                        const SizedBox(height: RwSpace.lg),
                        const _DemoNote(),
                        const Spacer(),
                        const SizedBox(height: RwSpace.lg),
                        const _Action(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CodeSection extends StatelessWidget {
  const _CodeSection({required this.intent});

  final OnboardingIntent intent;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final state = context.watch<OtpCubit>().state; // rebuilds on change
    final cubit = context.read<OtpCubit>(); // just calls methods
    final error = _errorFor(state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (intent == OnboardingIntent.signUp) OnboardingStepLabel(step: 2),
        const SizedBox(height: RwSpace.xs),
        Semantics(
          header: true,
          child: Text(
            'Enter the 6-digit code',
            style: RwType.headline.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: RwSpace.xs),
        Text(
          'We sent it by SMS to +44 7700 900123.',
          style: RwType.body.copyWith(color: t.inkMuted),
        ),
        TextButton(onPressed: () {}, child: const Text('Change number')),
        const SizedBox(height: RwSpace.md),
        RwCodeInput(
          autofocus: true,
          hasError: state.showsError,
          enabled: state.status != OtpStatus.locked,
          onChanged: cubit.codeChanged,
          onCompleted: (_) => cubit.verify(),
        ),
        if (error != null) ...[
          const SizedBox(height: RwSpace.xs),
          Semantics(
            liveRegion: true, // read aloud as soon as it appears
            child: Text(
              error,
              style: RwType.label.copyWith(
                color: t.failedInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

String? _errorFor(OtpState state) => switch (state.status) {
  OtpStatus.wrong =>
    "That code isn't right. "
        '${state.triesLeft} ${state.triesLeft == 1 ? 'try' : 'tries'} left.',
  OtpStatus.expired => 'That code has expired. Ask for a new one.',
  OtpStatus.locked => 'Too many tries. Try again in 10 minutes.',
  _ => null,
};

class _Action extends StatelessWidget {
  const _Action();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OtpCubit>().state;
    final isVerifying = state.status == OtpStatus.verifying;

    return FilledButton(
      onPressed: state.canVerify ? context.read<OtpCubit>().verify : null,
      child: isVerifying
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: RwTokens.of(context).disabledInk,
                semanticsLabel: 'Checking the code',
              ),
            )
          : const Text('Verify'),
    );
  }
}

class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) {
    final RwTokens t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: t.switchOff, width: 1.5),
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RwSpace.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RwSpace.xs,
          children: [
            Icon(Icons.info_outline, size: 18, color: t.inkMuted),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: RwType.caption.copyWith(
                    color: t.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                  children: [
                    const TextSpan(text: 'Demo build: '),
                    TextSpan(
                      text: '123456',
                      style: TextStyle(
                        color: t.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(text: ' verifies, '),
                    TextSpan(
                      text: '000000',
                      style: TextStyle(
                        color: t.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(
                      text: ' has expired, and three wrong codes lock entry for 10 minutes.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
