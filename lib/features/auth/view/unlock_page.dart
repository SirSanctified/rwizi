import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../bloc/auth_bloc.dart';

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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
