import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';

/// The four looks of [RwWalletButton], as in the component gallery.
enum RwWalletButtonState {
  /// "Add to phone wallet". Disabled when onPressed is null.
  ready,

  /// "Adding to wallet…", with a spinner. Ignores taps.
  adding,

  /// "In your phone wallet", in green. Ignores taps.
  added,

  /// "Phone wallet not available". Ignores taps.
  unavailable,
}

/// The Add to phone wallet button.
///
/// It copies neither Apple's nor Google's button on purpose: their
/// guidelines reserve those for real wallet support, and this app only
/// simulates it. A real release would use PKAddPassButton and Google's
/// official button instead.
class RwWalletButton extends StatelessWidget {
  const RwWalletButton({
    required this.onPressed,
    this.state = RwWalletButtonState.ready,
    super.key,
  });

  /// Called on tap in the ready state. Null disables the button.
  final VoidCallback? onPressed;
  final RwWalletButtonState state;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final enabled = state == RwWalletButtonState.ready && onPressed != null;

    final (Color fill, Color ink, String label) = switch (state) {
      RwWalletButtonState.ready when enabled => (
        t.ink,
        t.onInk,
        'Add to phone wallet',
      ),
      RwWalletButtonState.ready => (
        t.disabledFill,
        t.disabledInk,
        'Add to phone wallet',
      ),
      RwWalletButtonState.adding => (t.ink, t.onInk, 'Adding to wallet…'),
      RwWalletButtonState.added => (
        t.successTint,
        t.successInk,
        'In your phone wallet',
      ),
      RwWalletButtonState.unavailable => (
        t.disabledFill,
        t.disabledInk,
        'Phone wallet not available',
      ),
    };

    final Widget? icon = switch (state) {
      RwWalletButtonState.ready => Icon(
        Icons.account_balance_wallet_outlined,
        size: 20,
        color: ink,
      ),
      RwWalletButtonState.adding => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: ink),
      ),
      RwWalletButtonState.added => Icon(
        Icons.check_rounded,
        size: 20,
        color: ink,
      ),
      RwWalletButtonState.unavailable => null,
    };

    return Semantics(
      button: true,
      enabled: enabled,
      // Announced when the state changes: adding, then added.
      liveRegion: state != RwWalletButtonState.ready,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(RwRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            // Grows with large text instead of clipping it.
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RwSpace.md,
                vertical: RwSpace.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[icon, const SizedBox(width: 10)],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: RwType.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
