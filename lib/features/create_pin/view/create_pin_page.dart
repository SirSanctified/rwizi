import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../kyc/kyc_flow.dart';
import '../../onboarding/widgets/onboarding_header.dart';
import '../../onboarding/onboarding_intent.dart';
import '../bloc/create_pin_cubit.dart';
import '../bloc/create_pin_state.dart';

/// Step 3 of 4. Creates the cubit; everything below only draws its state.
class CreatePinPage extends StatelessWidget {
  const CreatePinPage({super.key, required this.intent});

  final OnboardingIntent intent;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CreatePinCubit(context.read<PinRepository>()),
      child: BlocListener<CreatePinCubit, CreatePinState>(
        listenWhen: (previous, current) => previous.phase != current.phase,
        listener: (context, state) {
          if (state.phase == PinPhase.saved) {
            final navigator = Navigator.of(context);
            switch (intent) {
              case OnboardingIntent.signUp:
                navigator.pushAndRemoveUntil(
                  KycFlow.route(entry: KycEntry.onboarding),
                  (route) => route.isFirst,
                );
              case OnboardingIntent.signIn:
                // Saving the PIN already switched AppGate to the tabs underneath,
                // so removing the onboarding screens reveals them.
                navigator.popUntil((route) => route.isFirst);
            }
          }
        },

        child: _CreatePinView(intent: intent),
      ),
    );
  }
}

class _CreatePinView extends StatelessWidget {
  const _CreatePinView({required this.intent});

  final OnboardingIntent intent;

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
                    children: [
                      if (intent == OnboardingIntent.signUp)
                        OnboardingHeader(step: 3),
                      SizedBox(height: RwSpace.lg),
                      _Prompt(intent: intent),
                      SizedBox(height: RwSpace.xl),
                      _Dots(),
                      SizedBox(height: RwSpace.md),
                      _Feedback(),
                      SizedBox(height: RwSpace.md),
                      _SecurityNote(),
                      Spacer(),
                      SizedBox(height: RwSpace.lg),
                      _Pad(),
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

class _Prompt extends StatelessWidget {
  const _Prompt({required this.intent});

  final OnboardingIntent intent;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    // select: rebuild only when the phase changes, not on every digit.
    final creating = context.select(
      (CreatePinCubit cubit) => cubit.state.phase == PinPhase.create,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (intent == OnboardingIntent.signUp)
          const OnboardingStepLabel(step: 3),
        const SizedBox(height: RwSpace.xs),
        Semantics(
          header: true,
          child: Text(
            creating ? 'Create a 6-digit PIN' : 'Enter your PIN again',
            style: RwType.headline.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: RwSpace.xs),
        Text(
          creating
              ? 'You’ll use it to unlock Rwizi and to approve every transfer.'
              : 'Type the same 6 digits to confirm.',
          style: RwType.body.copyWith(color: t.inkMuted),
        ),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CreatePinCubit>().state;
    return RwPinDots(filled: state.length, hasError: state.error != null);
  }
}

/// One line under the dots: a hint, an error, or progress.
class _Feedback extends StatelessWidget {
  const _Feedback();

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final state = context.watch<CreatePinCubit>().state;
    final muted = RwType.label.copyWith(color: t.inkMuted);
    final failed = RwType.label.copyWith(
      color: t.failedInk,
      fontWeight: FontWeight.w700,
    );

    final error = switch (state.error) {
      PinError.weak => 'That PIN is easy to guess. Try one without a pattern.',
      PinError.mismatch => 'Those PINs didn’t match. Choose your PIN again.',
      PinError.saveFailed => 'Your PIN couldn’t be saved. Please try again.',
      null => null,
    };

    if (error != null) {
      return Semantics(
        liveRegion: true,
        child: Text(error, textAlign: TextAlign.center, style: failed),
      );
    }

    return switch (state.phase) {
      PinPhase.create => Text(
        'Avoid 123456, your birth year or repeated digits',
        textAlign: TextAlign.center,
        style: muted,
      ),
      PinPhase.confirm => Center(
        child: TextButton(
          onPressed: context.read<CreatePinCubit>().startOver,
          child: const Text('Start again'),
        ),
      ),
      PinPhase.saving => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: RwSpace.xs,
        children: [
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          Flexible(child: Text('Saving your PIN securely…', style: muted)),
        ],
      ),
      PinPhase.saved => const SizedBox.shrink(),
    };
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: const BorderRadius.all(Radius.circular(RwRadius.lg)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RwSpace.sm),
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
                dimension: 32,
                child: Icon(Icons.lock_outline, size: 18, color: t.primary),
              ),
            ),
            Expanded(
              child: Text(
                'Your PIN never leaves this phone. Rwizi stores only a salted '
                'hash of it, inside the phone’s secure keystore.',
                style: RwType.caption.copyWith(
                  color: t.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pad extends StatelessWidget {
  const _Pad();

  @override
  Widget build(BuildContext context) {
    final enabled = context.select(
      (CreatePinCubit cubit) => cubit.state.acceptsInput,
    );
    return RwKeypad(
      enabled: enabled,
      onDigit: (d) => context.read<CreatePinCubit>().digitPressed(d),
      onDelete: context.read<CreatePinCubit>().deletePressed,
    );
  }
}
