import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../bloc/send_cubit.dart';
import '../recipient_text.dart';

/// How the PIN sheet closed. Null from [showPinSheet] means cancelled.
sealed class PinSheetOutcome {
  const PinSheetOutcome();
}

/// The PIN was right and the send was tried: here's the answer.
final class PinApproved extends PinSheetOutcome {
  const PinApproved(this.result);

  final TransferResult result;
}

/// Three wrong PINs in a row. Nothing was sent.
final class PinTooManyTries extends PinSheetOutcome {
  const PinTooManyTries();
}

/// Asks for the PIN, then sends. Open it from inside the flow, so the
/// sheet sits under the flow's SendCubit.
Future<PinSheetOutcome?> showPinSheet(BuildContext context) {
  return showModalBottomSheet<PinSheetOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Dragging would skip PopScope and could close the sheet mid-send, so
    // the sheet closes with its own button instead.
    enableDrag: false,
    builder: (_) => const PinSheet(),
  );
}

class PinSheet extends StatefulWidget {
  const PinSheet({super.key});

  /// Wrong PINs allowed before the sheet gives up.
  static const int maxTries = 3;

  @override
  State<PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<PinSheet> {
  // Same rule as the unlock screen: the digits stay here until all six are
  // in, then go to the cubit and are cleared at once.
  String _entry = '';
  int _wrong = 0;

  Future<void> _onDigit(int digit) async {
    if (_entry.length == PinRules.length) return;
    setState(() => _entry += '$digit');
    if (_entry.length < PinRules.length) return;

    final pin = _entry;
    setState(() => _entry = '');
    final result = await context.read<SendCubit>().approve(pin);
    if (!mounted) return;

    if (result != null) {
      Navigator.of(context).pop(PinApproved(result));
    } else if (_wrong + 1 >= PinSheet.maxTries) {
      Navigator.of(context).pop(const PinTooManyTries());
    } else {
      setState(() => _wrong++);
    }
  }

  void _onDelete() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final state = context.watch<SendCubit>().state;
    final sending = state.sending;
    final total = state.quote!.totalFor(state.sendPence ?? 0);
    final left = PinSheet.maxTries - _wrong;

    final String status;
    if (sending) {
      status = 'Sending…';
    } else if (_wrong > 0) {
      status =
          'That PIN isn’t right. $left ${left == 1 ? 'try' : 'tries'} left.';
    } else {
      status = ' ';
    }

    return PopScope<Object?>(
      // No closing while the money is on its way: the answer must reach the
      // review screen.
      canPop: !sending,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          RwSpace.lg,
          RwSpace.xs,
          RwSpace.lg,
          RwSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Cancel',
                onPressed: sending ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                'Enter your PIN to send',
                textAlign: TextAlign.center,
                style: RwType.headline.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'You pay ${Formats.gbp(total)} to ${state.recipient.shortName}',
              textAlign: TextAlign.center,
              style: RwType.body.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: RwSpace.lg),
            RwPinDots(filled: _entry.length, hasError: _wrong > 0 && !sending),
            const SizedBox(height: RwSpace.sm),
            SizedBox(
              height: 22,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (sending) ...[
                    const SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: RwSpace.xs),
                  ],
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      status,
                      style: RwType.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: sending ? tokens.inkMuted : tokens.failedInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RwSpace.sm),
            RwKeypad(
              enabled: !sending,
              onDigit: _onDigit,
              onDelete: _onDelete,
            ),
            const SizedBox(height: RwSpace.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: tokens.inkMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Transfers always need your PIN, even with Face ID on.',
                    textAlign: TextAlign.center,
                    style: RwType.caption.copyWith(color: tokens.inkMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
