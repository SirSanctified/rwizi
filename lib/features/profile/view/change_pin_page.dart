import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../create_pin/bloc/create_pin_cubit.dart';
import '../../create_pin/bloc/create_pin_state.dart';

/// Choose a new PIN and type it again. Opened from Profile after the
/// current PIN was checked; pops true once the new one is saved.
///
/// The steps and rules are CreatePinCubit's, the same as onboarding: a weak
/// PIN is refused, a mismatch starts over, and the PIN is only kept until
/// it's hashed. Only the words differ.
class ChangePinPage extends StatelessWidget {
  const ChangePinPage({super.key});

  static Route<bool> route() {
    return MaterialPageRoute<bool>(builder: (_) => const ChangePinPage());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CreatePinCubit(context.read<PinRepository>()),
      child: const _ChangePinView(),
    );
  }
}

class _ChangePinView extends StatelessWidget {
  const _ChangePinView();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);

    return BlocConsumer<CreatePinCubit, CreatePinState>(
      listenWhen: (before, now) =>
          now.phase == PinPhase.saved && before.phase != PinPhase.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) {
        final cubit = context.read<CreatePinCubit>();
        final confirming = state.phase == PinPhase.confirm;
        final saving = state.phase == PinPhase.saving;

        final feedback = switch (state.error) {
          PinError.weak => 'That PIN is easy to guess. Choose another.',
          PinError.mismatch => 'Those didn’t match. Choose your new PIN again.',
          PinError.saveFailed =>
            'We couldn’t save it. Your old PIN still works. Try again.',
          null => saving ? 'Saving your new PIN…' : ' ',
        };

        return PopScope<Object?>(
          canPop: !saving,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                'Change PIN',
                style: RwType.title.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            body: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(RwSpace.lg),
                child: Column(
                  children: [
                    const Spacer(),
                    Semantics(
                      header: true,
                      child: Text(
                        confirming
                            ? 'Type your new PIN again'
                            : 'Choose a new PIN',
                        textAlign: TextAlign.center,
                        style: RwType.headline.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      confirming
                          ? 'So we know it’s the one you meant.'
                          : 'Six digits that aren’t easy to guess, like '
                                '123456 or a birthday.',
                      textAlign: TextAlign.center,
                      style: RwType.body.copyWith(color: tokens.inkMuted),
                    ),
                    const SizedBox(height: RwSpace.xl),
                    RwPinDots(
                      filled: state.length,
                      hasError: state.error != null,
                    ),
                    const SizedBox(height: RwSpace.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        feedback,
                        textAlign: TextAlign.center,
                        style: RwType.label.copyWith(
                          fontWeight: FontWeight.w700,
                          color: state.error != null
                              ? tokens.failedInk
                              : tokens.inkMuted,
                        ),
                      ),
                    ),
                    if (confirming)
                      TextButton(
                        onPressed: cubit.startOver,
                        child: const Text('Start again'),
                      ),
                    const Spacer(),
                    RwKeypad(
                      enabled: state.acceptsInput,
                      onDigit: cubit.digitPressed,
                      onDelete: cubit.deletePressed,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
