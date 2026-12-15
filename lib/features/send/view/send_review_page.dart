import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../activity/activity.dart';
import '../bloc/send_cubit.dart';
import '../recipient_text.dart';
import '../send_flow.dart';
import '../../../core/ui/snack.dart';
import 'transfer_result_page.dart';
import 'widgets/rate_lock_chip.dart';

/// Everything about the transfer on one screen, then the PIN.
class SendReviewPage extends StatefulWidget {
  const SendReviewPage({super.key});

  @override
  State<SendReviewPage> createState() => _SendReviewPageState();
}

class _SendReviewPageState extends State<SendReviewPage> {
  Future<void> _send() async {
    final cubit = context.read<SendCubit>();
    final state = cubit.state;
    final total = state.quote!.totalFor(state.sendPence ?? 0);
    final outcome = await showRwPinSheet<TransferResult>(
      context,
      title: 'Enter your PIN to send',
      message: 'You pay ${Formats.gbp(total)} to ${state.recipient.shortName}',
      footnote: 'Transfers always need your PIN, even with Face ID on.',
      busyLabel: 'Sending…',
      pinLength: PinRules.length,
      // A right PIN sends in the same step; approve returns null for a
      // wrong PIN, which is the sheet's "try again".
      onSubmit: cubit.approve,
    );
    if (!mounted || outcome == null) return;

    switch (outcome) {
      case RwPinTooManyTries():
        showSnack(context, 'Too many wrong PINs. Nothing was sent.');
      case RwPinAccepted(value: final result):
        await _handle(result);
    }
  }

  Future<void> _handle(TransferResult result) async {
    switch (result) {
      case TransferSent(:final transfer):
        // The flow's history goes: nothing to go back to once it's sent.
        unawaited(
          Navigator.of(
            context,
          ).pushAndRemoveUntil(TransferSentPage.route(transfer), (_) => false),
        );
      case TransferDeclined(reason: DeclineReason.quoteExpired):
        await context.read<SendCubit>().refreshQuote();
        if (mounted) {
          showSnack(
            context,
            'The rate changed before we could send. Nothing was sent: check '
            'the new rate, then send.',
          );
        }
      case TransferDeclined(reason: DeclineReason.insufficientFunds):
        await _problem(
          SendProblem.notEnoughMoney,
          DeclineReason.insufficientFunds.code,
        );
      case TransferDeclined(reason: DeclineReason.accountRejected):
        await _problem(
          SendProblem.accountRejected,
          DeclineReason.accountRejected.code,
        );
      case TransferTimedOut(:final code):
        await _problem(SendProblem.noAnswer, code);
    }
  }

  /// Shows the failure page, then does what it asked.
  Future<void> _problem(SendProblem problem, String code) async {
    final cubit = context.read<SendCubit>();
    final state = cubit.state;
    final navigator = Navigator.of(context);

    final action = await navigator.push(
      TransferFailedPage.route(
        problem: problem,
        code: code,
        reference: cubit.reference ?? '',
        recipient: state.recipient,
        totalPence: state.quote!.totalFor(state.sendPence ?? 0),
        balancePence: state.wallet?.balancePence ?? 0,
      ),
    );
    if (!mounted) return;

    switch (action) {
      case ProblemAction.tryAgain:
        // Same amount, so the same reference: a repeat, never a second
        // transfer.
        await _send();
      case ProblemAction.changeAmount:
        navigator.popUntil((route) => route.isFirst);
      case ProblemAction.chooseRecipient:
        leaveSendFlow(context, const SendExitRecipients());
      case ProblemAction.home:
        leaveSendFlow(context, const SendExitHome());
      case null:
        break; // Back: stay here.
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SendCubit>().state;
    final recipient = state.recipient;
    final quote = state.quote!;
    final send = state.sendPence ?? 0;
    final busy = state.sending || state.refreshingQuote;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Review transfer',
          style: RwType.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [if (kDebugMode) const _DebugFailMenu()],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      RwSpace.screen,
                      RwSpace.xs,
                      RwSpace.screen,
                      RwSpace.md,
                    ),
                    children: [
                      _Headline(
                        recipient: recipient,
                        receiveCents: quote.receiveCentsFor(send),
                      ),
                      const SizedBox(height: RwSpace.md),
                      RwDetailRows(
                        rows: [
                          RwDetailRow('To', value: recipient.displayName),
                          RwDetailRow('Paid to', value: recipient.accountLine),
                          RwDetailRow('Arrives', value: recipient.arrivalNote),
                        ],
                      ),
                      const SizedBox(height: RwSpace.sm),
                      RwDetailRows(
                        rows: [
                          RwDetailRow('To', value: recipient.displayName),
                          RwDetailRow('Paid to', value: recipient.accountLine),
                          RwDetailRow('Arrives', value: recipient.arrivalNote),
                        ],
                      ),
                      const SizedBox(height: RwSpace.sm),
                      RwDetailRows(
                        rows: [
                          RwDetailRow(
                            'You send',
                            value: Formats.gbp(send),
                            tabular: true,
                          ),
                          RwDetailRow(
                            'Transfer fee',
                            value: Formats.gbp(quote.feePence),
                            tabular: true,
                          ),
                          RwDetailRow(
                            'Exchange rate',
                            value: '£1 = \$${quote.rate}',
                            tabular: true,
                            below: RateLockChip(
                              lockedUntil: quote.lockedUntil,
                              refreshing: state.refreshingQuote,
                              onRefresh: () =>
                                  context.read<SendCubit>().refreshQuote(),
                            ),
                          ),
                          RwDetailRow(
                            'You pay',
                            value: Formats.gbp(quote.totalFor(send)),
                            tabular: true,
                            strong: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: RwSpace.sm),
                      const RwNote(
                        'Check the details: once it’s sent, a transfer can’t '
                        'be cancelled.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                RwSpace.screen,
                RwSpace.xs,
                RwSpace.screen,
                RwSpace.md,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : _send,
                    child: Text('Send ${Formats.gbp(quote.totalFor(send))}'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The avatar and "Mum gets $190.26": what the transfer is, at a glance.
class _Headline extends StatelessWidget {
  const _Headline({required this.recipient, required this.receiveCents});

  final Recipient recipient;
  final int receiveCents;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return MergeSemantics(
      child: Column(
        children: [
          const SizedBox(height: RwSpace.xs),
          TransactionAvatar(
            avatar: recipient.avatarKind,
            palette: recipient.palette,
            initials: recipient.initials,
            size: 56,
          ),
          const SizedBox(height: RwSpace.sm),
          Text(
            '${recipient.shortName} gets',
            style: RwType.body.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: RwSpace.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Formats.usd(receiveCents),
              style: RwType.display.tabular.copyWith(
                fontSize: 38,
                letterSpacing: -1,
                color: tokens.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug builds only: makes the mock fail the next send, so each failure
/// page can be seen without special amounts or names.
class _DebugFailMenu extends StatelessWidget {
  const _DebugFailMenu();

  @override
  Widget build(BuildContext context) {
    final repository = context.read<TransferRepository>();
    if (repository is! MockTransferRepository) return const SizedBox.shrink();

    return PopupMenuButton<MockSendFailure>(
      tooltip: 'Debug: make the next send fail',
      icon: const Icon(Icons.bug_report_outlined),
      onSelected: (failure) {
        repository.failNextSend(failure);
        showSnack(context, 'Debug: the next send will fail (${failure.name}).');
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: MockSendFailure.timeout,
          child: Text('Next send: no answer (NET-504)'),
        ),
        PopupMenuItem(
          value: MockSendFailure.insufficientFunds,
          child: Text('Next send: not enough money (BAL-402)'),
        ),
        PopupMenuItem(
          value: MockSendFailure.accountRejected,
          child: Text('Next send: account rejected (ACC-403)'),
        ),
      ],
    );
  }
}
