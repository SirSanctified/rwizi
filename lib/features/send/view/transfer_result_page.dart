import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/ui/illustration.dart';
import '../../../core/ui/snack.dart';
import '../recipient_text.dart';
import '../send_flow.dart';

// Not ResultKind values: these pages need the transfer's own words (a name,
// an amount, a reference), and ResultKind's text is fixed per value. Both
// use the same RwResultPage, so they look the same.

/// The money's on its way.
class TransferSentPage extends StatelessWidget {
  const TransferSentPage({required this.transfer, super.key});

  final Transfer transfer;

  static Route<void> route(Transfer transfer) {
    return MaterialPageRoute<void>(
      builder: (_) => TransferSentPage(transfer: transfer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipient = transfer.recipient;
    void done() => leaveSendFlow(context, const SendExitHome());

    return PopScope<Object?>(
      // Nothing to go back to: Back means Done.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) done();
      },
      child: RwResultPage(
        tone: RwResultTone.success,
        illustration: const IllustrationImage(Illustration.transferSent),
        title: 'Your money is on its way',
        message: recipient.successMessage(Formats.usd(transfer.receiveCents)),
        details: _SentDetails(transfer: transfer),
        primary: (label: 'Done', onPressed: done),
        secondary: (
          label: 'Track transfer',
          onPressed: () => leaveSendFlow(context, SendExitTrack(transfer.id)),
        ),
      ),
    );
  }
}

class _SentDetails extends StatelessWidget {
  const _SentDetails({required this.transfer});

  final Transfer transfer;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: transfer.reference));
    showSnack(context, 'Reference copied');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: RwDetailRows(
        rows: [
          RwDetailRow(
            'Reference',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Plain Text: SelectableText needs a bounded width, which a
                // Row doesn't give. The copy button does the job instead.
                Text(
                  transfer.reference,
                  style: RwType.label.tabular.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy reference',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _copy(context),
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: tokens.primary,
                  ),
                ),
              ],
            ),
          ),
          RwDetailRow(
            'You paid',
            value: Formats.gbp(transfer.totalPence),
            tabular: true,
          ),
          RwDetailRow(
            '${transfer.recipient.shortName} gets',
            value: Formats.usd(transfer.receiveCents),
            tabular: true,
          ),
          RwDetailRow('Rate', value: '£1 = \$${transfer.rate}', tabular: true),
        ],
      ),
    );
  }
}

/// Why a send failed, as far as the person needs to know. The rate lock
/// ending isn't here: the review screen deals with that itself.
enum SendProblem { noAnswer, notEnoughMoney, accountRejected }

/// The buttons a failure page can offer. The review screen does each one.
enum ProblemAction {
  tryAgain('Try again'),
  changeAmount('Change amount'),
  chooseRecipient('Choose another recipient'),
  home('Back to home');

  const ProblemAction(this.label);

  final String label;
}

/// One failed send: what happened, what to do, and the codes for support.
/// Pops with the chosen [ProblemAction]; Back pops with null, which leaves
/// the person on the review screen.
class TransferFailedPage extends StatelessWidget {
  const TransferFailedPage({
    required this.problem,
    required this.code,
    required this.reference,
    required this.recipient,
    required this.totalPence,
    required this.balancePence,
    required this.onAction,
    super.key,
  });

  final SendProblem problem;

  /// The server's error code, like NET-504.
  final String code;
  final String reference;
  final Recipient recipient;
  final int totalPence;
  final int balancePence;
  final ValueChanged<ProblemAction> onAction;

  static Route<ProblemAction> route({
    required SendProblem problem,
    required String code,
    required String reference,
    required Recipient recipient,
    required int totalPence,
    required int balancePence,
  }) {
    return MaterialPageRoute<ProblemAction>(
      builder: (context) => TransferFailedPage(
        problem: problem,
        code: code,
        reference: reference,
        recipient: recipient,
        totalPence: totalPence,
        balancePence: balancePence,
        onAction: (action) => Navigator.of(context).pop(action),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, message, tips, primary) = switch (problem) {
      SendProblem.noAnswer => (
        'Your transfer didn’t go through',
        'We didn’t get an answer in time, so nothing was sent and your '
            'balance hasn’t changed.',
        [
          const RwTip(
            'Check your connection and try again',
            icon: Icons.sync_rounded,
            detail:
                'Trying again keeps the same reference, so you can’t '
                'pay twice.',
          ),
          RwTip(
            'Your ${Formats.gbp(totalPence)} is safe',
            icon: Icons.account_balance_wallet_outlined,
            detail: 'Nothing left your Rwizi balance.',
          ),
        ],
        ProblemAction.tryAgain,
      ),
      SendProblem.notEnoughMoney => (
        'Not enough in your balance',
        'This transfer needs ${Formats.gbp(totalPence)} with the fee, and '
            'your balance is ${Formats.gbp(balancePence)}. Nothing was sent.',
        const [
          RwTip('Send a smaller amount', icon: Icons.edit_outlined),
          RwTip(
            'Or add money first',
            icon: Icons.add_rounded,
            detail: 'Top up your balance, then send.',
          ),
        ],
        ProblemAction.changeAmount,
      ),
      SendProblem.accountRejected => (
        '${recipient.shortName}’s account turned this down',
        'Their account couldn’t take this transfer. Nothing was sent, and '
            'your balance hasn’t changed.',
        [
          RwTip(
            'Check their account details',
            icon: Icons.person_search_outlined,
            detail: 'Ask ${recipient.shortName} which account to use.',
          ),
          const RwTip(
            'Or send to someone else for now',
            icon: Icons.group_outlined,
          ),
        ],
        ProblemAction.chooseRecipient,
      ),
    };

    return RwResultPage(
      tone: RwResultTone.failure,
      illustration: const IllustrationImage(Illustration.transferFailed),
      title: title,
      message: message,
      details: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: RwTipList(tips: tips, footnote: 'Error $code · Ref $reference'),
      ),
      primary: (label: primary.label, onPressed: () => onAction(primary)),
      secondary: (
        label: ProblemAction.home.label,
        onPressed: () => onAction(ProblemAction.home),
      ),
    );
  }
}
