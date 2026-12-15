import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../bloc/auth_bloc.dart';
import '../../../app/settings_cubit.dart';
import '../../../services/biometric_service.dart';

/// The PIN screen that covers the app when it locks.
///
/// It sits above the Navigator (see LockCover), so it can't push routes, and
/// there's no Overlay: a Tooltip, TextField or dialog here would throw. Keep
/// it to the keypad and, later, a Face ID button.
class UnlockPage extends StatefulWidget {
  const UnlockPage({super.key});

  @override
  State<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<UnlockPage> {
  // The digits stay in this widget until all six are in; then they go to
  // AuthBloc and are cleared at once.
  String _entry = '';

  /// What the phone unlocks with, once checked, and only if the person
  /// turned it on in Profile. Null leaves the keypad's gap empty.
  BiometricKind? _biometric;

  @override
  void initState() {
    super.initState();
    // After the first frame, so the lock is on screen before the system
    // prompt slides over it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerBiometrics());
  }

  Future<void> _offerBiometrics() async {
    if (!context.read<SettingsCubit>().state.biometricUnlock) return;
    final kind = await context.read<BiometricService>().available();
    // Face ID removed in the phone's settings since: just the keypad.
    if (!mounted || kind == null) return;
    setState(() => _biometric = kind);
    await _useBiometrics();
  }

  /// The system prompt. Cancelling or failing leaves the keypad, which
  /// always works.
  Future<void> _useBiometrics() async {
    final kind = _biometric;
    if (kind == null) return;
    final passed = await context.read<BiometricService>().authenticate(
      'Unlock Rwizi with ${kind.label}',
    );
    if (passed && mounted) {
      context.read<AuthBloc>().add(const BiometricUnlocked());
    }
  }

  void _onDigit(int digit) {
    if (_entry.length == PinRules.length) return;
    setState(() => _entry += '$digit');
    if (_entry.length == PinRules.length) {
      context.read<AuthBloc>().add(UnlockRequested(_entry));
      setState(() => _entry = '');
    }
  }

  void _onDelete() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final (checking, failed) = context.select(
      (AuthBloc bloc) => (bloc.state.isChecking, bloc.state.unlockFailed),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(RwSpace.lg),
          child: Column(
            children: [
              const Spacer(),
              Semantics(
                header: true,
                child: Text(
                  'Enter your PIN',
                  style: RwType.headline.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: RwSpace.xl),
              RwPinDots(filled: _entry.length, hasError: failed),
              const SizedBox(height: RwSpace.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  failed ? 'That PIN isn’t right. Try again.' : ' ',
                  textAlign: TextAlign.center,
                  style: RwType.label.copyWith(
                    color: t.failedInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              RwKeypad(
                enabled: !checking,
                onDigit: _onDigit,
                onDelete: _onDelete,
                onBiometric: _biometric == null ? null : _useBiometrics,
                biometricLabel: 'Unlock with ${_biometric?.label ?? ''}',
                biometricIcon: _biometric == BiometricKind.face
                    ? Icons.face_outlined
                    : Icons.fingerprint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
