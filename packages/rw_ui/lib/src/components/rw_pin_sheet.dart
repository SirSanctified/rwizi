import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';
import 'rw_keypad.dart';
import 'rw_pin_dots.dart';

/// How the PIN sheet ended. Null from [showRwPinSheet] means cancelled.
sealed class RwPinSheetResult<T extends Object> {
  const RwPinSheetResult();
}

/// The PIN was right; [value] is what onSubmit returned with it.
final class RwPinAccepted<T extends Object> extends RwPinSheetResult<T> {
  const RwPinAccepted(this.value);

  final T value;
}

/// Too many wrong PINs in a row. onSubmit never returned a value.
final class RwPinTooManyTries<T extends Object> extends RwPinSheetResult<T> {
  const RwPinTooManyTries();
}

/// Opens [RwPinSheet] as a bottom sheet over the whole app.
///
/// [onSubmit] gets the digits and returns a value when the PIN was right,
/// or null when it was wrong. It can do more than check: Send sends the
/// money in the same call, so a right PIN and the transfer are one step.
Future<RwPinSheetResult<T>?> showRwPinSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required Future<T?> Function(String pin) onSubmit,
  String? message,
  String? footnote,
  String busyLabel = 'Checking…',
  int pinLength = 6,
  int maxTries = 3,
}) {
  return showModalBottomSheet<RwPinSheetResult<T>>(
    context: context,
    // Over the tab bar, whichever navigator the caller is in.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    // Dragging would skip PopScope and could close it mid-submit.
    enableDrag: false,
    builder: (_) => RwPinSheet<T>(
      title: title,
      message: message,
      footnote: footnote,
      busyLabel: busyLabel,
      pinLength: pinLength,
      maxTries: maxTries,
      onSubmit: onSubmit,
    ),
  );
}

/// Asks for the PIN: dots, a status line, the keypad, and a close button.
///
/// It knows nothing about how a PIN is checked: the app passes onSubmit,
/// so rw_ui stays free of repositories.
class RwPinSheet<T extends Object> extends StatefulWidget {
  const RwPinSheet({
    required this.title,
    required this.onSubmit,
    this.message,
    this.footnote,
    this.busyLabel = 'Checking…',
    this.pinLength = 6,
    this.maxTries = 3,
    super.key,
  });

  final String title;

  /// Under the title: "You pay £151.99 to Mum".
  final String? message;

  /// At the bottom, by a lock: "Transfers always need your PIN…".
  final String? footnote;

  /// Shown while onSubmit runs: "Checking…", "Sending…".
  final String busyLabel;
  final int pinLength;

  /// Wrong PINs allowed before the sheet gives up.
  final int maxTries;
  final Future<T?> Function(String pin) onSubmit;

  @override
  State<RwPinSheet<T>> createState() => _RwPinSheetState<T>();
}

class _RwPinSheetState<T extends Object> extends State<RwPinSheet<T>> {
  // The digits stay here until all are in, then go to onSubmit and are
  // cleared at once.
  String _entry = '';
  int _wrong = 0;
  bool _busy = false;

  Future<void> _onDigit(int digit) async {
    if (_busy || _entry.length == widget.pinLength) return;
    setState(() => _entry += '$digit');
    if (_entry.length < widget.pinLength) return;

    final pin = _entry;
    setState(() {
      _entry = '';
      _busy = true;
    });
    final value = await widget.onSubmit(pin);
    if (!mounted) return;

    if (value != null) {
      Navigator.of(context).pop(RwPinAccepted<T>(value));
    } else if (_wrong + 1 >= widget.maxTries) {
      Navigator.of(context).pop(RwPinTooManyTries<T>());
    } else {
      setState(() {
        _wrong++;
        _busy = false;
      });
    }
  }

  void _onDelete() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final left = widget.maxTries - _wrong;
    final showError = _wrong > 0 && !_busy;
    final status = _busy
        ? widget.busyLabel
        : showError
        ? 'That PIN isn’t right. $left ${left == 1 ? 'try' : 'tries'} left.'
        : ' ';

    return PopScope<Object?>(
      // No closing while onSubmit runs: its answer must reach the caller.
      canPop: !_busy,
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
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                widget.title,
                textAlign: TextAlign.center,
                style: RwType.headline.copyWith(
                  fontWeight: FontWeight.w800,
                  color: t.ink,
                ),
              ),
            ),
            if (widget.message case final message?) ...[
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: RwType.body.copyWith(color: t.inkMuted),
              ),
            ],
            const SizedBox(height: RwSpace.lg),
            RwPinDots(
              filled: _entry.length,
              length: widget.pinLength,
              hasError: showError,
            ),
            const SizedBox(height: RwSpace.sm),
            SizedBox(
              height: 22,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_busy) ...[
                    SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: t.primary,
                      ),
                    ),
                    const SizedBox(width: RwSpace.xs),
                  ],
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      status,
                      style: RwType.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: _busy ? t.inkMuted : t.failedInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RwSpace.sm),
            RwKeypad(enabled: !_busy, onDigit: _onDigit, onDelete: _onDelete),
            if (widget.footnote case final footnote?) ...[
              const SizedBox(height: RwSpace.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: t.inkMuted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      footnote,
                      textAlign: TextAlign.center,
                      style: RwType.caption.copyWith(color: t.inkMuted),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
