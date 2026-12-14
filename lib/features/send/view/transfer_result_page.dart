import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/ui/illustration.dart';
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
          onPressed: () =>
              leaveSendFlow(context, SendExitTrack(transfer.id)),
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Reference copied')));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final label = RwType.label.copyWith(
      fontWeight: FontWeight.w600,
      color: tokens.inkMuted,
    );
    final value = RwType.label.tabular.copyWith(fontWeight: FontWeight.w800);

    Widget row(String name, String text) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(name, style: label)),
            Text(text, style: value),
          ],
        ),
      ),
    );

    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 8),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(RwRadius.lg),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Reference', style: label)),
              // Plain Text: SelectableText needs a bounded width, which a
              // Row doesn't give. The copy button does the job instead.
              Text(transfer.reference, style: value),
              IconButton(
                tooltip: 'Copy reference',
                onPressed: () => _copy(context),
                icon: Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: tokens.primary,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                row('You paid', Formats.gbp(transfer.totalPence)),
                row(
                  '${transfer.recipient.shortName} gets',
                  Formats.usd(transfer.receiveCents),
                ),
                row('Rate', '£1 = \$${transfer.rate}'),
              ],
            ),
          ),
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
        const [
          'Check you’re connected, then try again.',
          'Trying again is safe: it keeps the same reference, so you can’t '
              'pay twice.',
        ],
        ProblemAction.tryAgain,
      ),
      SendProblem.notEnoughMoney => (
        'Not enough in your balance',
        'This transfer needs ${Formats.gbp(totalPence)} with the fee, and '
            'your balance is ${Formats.gbp(balancePence)}. Nothing was sent.',
        const ['Send a smaller amount.', 'Or add money to your balance first.'],
        ProblemAction.changeAmount,
      ),
      SendProblem.accountRejected => (
        '${recipient.shortName}’s account turned this down',
        'Their account couldn’t take this transfer. Nothing was sent, and '
            'your balance hasn’t changed.',
        const [
          'Check their account details with them.',
          'Or send to someone else for now.',
        ],
        ProblemAction.chooseRecipient,
      ),
    };

    return RwResultPage(
      tone: RwResultTone.failure,
      illustration: const IllustrationImage(Illustration.transferFailed),
      title: title,
      message: message,
      details: _ProblemDetails(tips: tips, code: code, reference: reference),
      primary: (label: primary.label, onPressed: () => onAction(primary)),
      secondary: (
        label: ProblemAction.home.label,
        onPressed: () => onAction(ProblemAction.home),
      ),
    );
  }
}

class _ProblemDetails extends StatelessWidget {
  const _ProblemDetails({
    required this.tips,
    required this.code,
    required this.reference,
  });

  final List<String> tips;
  final String code;
  final String reference;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final tipStyle = RwType.label.copyWith(
      fontWeight: FontWeight.w500,
      color: tokens.ink,
    );

    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(RwSpace.md),
      decoration: BoxDecoration(
        color: tokens.sandTint,
        borderRadius: BorderRadius.circular(RwRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: RwSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: tokens.primary,
                    ),
                  ),
                  const SizedBox(width: RwSpace.xs),
                  Expanded(child: Text(tip, style: tipStyle)),
                ],
              ),
            ),
          Divider(height: RwSpace.md, color: tokens.switchOff),
          // Selectable, so it can be pasted into a message to support.
          SelectableText(
            'Error $code · Ref $reference',
            style: RwType.caption.tabular.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
