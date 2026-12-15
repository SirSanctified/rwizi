import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../wallet_text.dart';

/// Stands in for the wallet's own sheet. On a real phone the platform draws
/// it (Apple's PKAddPaymentPassViewController, or Google Wallet's add-card
/// sheet) and the app can't change it. This one shows what those show: the
/// card, which wallet it's going into, and the issuer's terms to accept.
///
/// Returns true when the person agreed.
Future<bool> showSimulatedWalletSheet(
  BuildContext context, {
  required RwiziCard card,
  required PhoneWallet wallet,
}) async {
  final agreed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    // Android sheets have a handle; Apple's has a Cancel button instead.
    showDragHandle: wallet == PhoneWallet.google,
    builder: (_) => SimulatedWalletSheet(card: card, wallet: wallet),
  );
  return agreed ?? false;
}

class SimulatedWalletSheet extends StatelessWidget {
  const SimulatedWalletSheet({
    required this.card,
    required this.wallet,
    super.key,
  });

  final RwiziCard card;
  final PhoneWallet wallet;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final apple = wallet == PhoneWallet.apple;
    void agree() => Navigator.of(context).pop(true);
    void cancel() => Navigator.of(context).pop(false);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        RwSpace.lg,
        apple ? RwSpace.xs : 0,
        RwSpace.lg,
        RwSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (apple)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: cancel, child: const Text('Cancel')),
            ),
          Semantics(
            header: true,
            child: Text(
              'Add to ${wallet.label}',
              textAlign: TextAlign.center,
              style: RwType.headline.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: RwSpace.md),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: RwCardTile(
                last4: card.last4,
                holderName: card.holderName,
                statusLabel: 'Active',
              ),
            ),
          ),
          const SizedBox(height: RwSpace.sm),
          Text(
            '${card.holderName} · Rwizi debit •• ${card.last4}',
            textAlign: TextAlign.center,
            style: RwType.label.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: RwSpace.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.sandTint,
              borderRadius: BorderRadius.circular(RwRadius.lg),
            ),
            child: Padding(
              padding: const EdgeInsets.all(RwSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rwizi card terms',
                    style: RwType.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: RwSpace.xxs),
                  Text(
                    'By adding this card, you agree that Rwizi can share '
                    'your card details with ${wallet.label} so you can pay '
                    'with ${wallet.device}. Your balance and limits stay the '
                    'same.',
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: RwSpace.sm),
          Text(
            'Simulated: on a real phone, ${wallet.label} shows this sheet '
            'and Rwizi can’t change it.',
            textAlign: TextAlign.center,
            style: RwType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: RwSpace.md),
          FilledButton(onPressed: agree, child: Text(wallet.agreeLabel)),
          if (!apple) ...[
            const SizedBox(height: RwSpace.xs),
            TextButton(onPressed: cancel, child: const Text('Cancel')),
          ],
        ],
      ),
    );
  }
}
