import 'package:flutter/foundation.dart';
import 'package:rw_core/rw_core.dart';

import 'transaction_row.dart';

/// How a timeline step is drawn: a green tick, the blue "in progress" ring,
/// or a red cross.
enum TimelineStepState { done, current, failed }

@immutable
final class TimelineStep {
  const TimelineStep({
    required this.title,
    required this.time,
    required this.state,
  });

  /// "Sent to Highveld Bank".
  final String title;

  /// "12 Dec, 16:42", or "Expected by 13 Dec, 12:00" for the step to come.
  final String time;
  final TimelineStepState state;

  /// The step read as one sentence: "Sent to Highveld Bank, 12 Dec, 16:42,
  /// done".
  String get semanticsLabel =>
      '$title, $time, ${switch (state) {
        TimelineStepState.done => 'done',
        TimelineStepState.current => 'in progress',
        TimelineStepState.failed => 'failed',
      }}';

  @override
  bool operator ==(Object other) =>
      other is TimelineStep &&
      other.title == title &&
      other.time == time &&
      other.state == state;

  @override
  int get hashCode => Object.hash(title, time, state);
}

/// One label and value in the details card: "Reference  RWZ-4K7P-11ZM".
@immutable
final class DetailLine {
  const DetailLine(this.label, this.value, {this.selectable = false});

  final String label;
  final String value;

  /// Can be long-pressed and copied on its own, like the reference.
  final bool selectable;

  @override
  bool operator ==(Object other) =>
      other is DetailLine &&
      other.label == label &&
      other.value == value &&
      other.selectable == selectable;

  @override
  int get hashCode => Object.hash(label, value, selectable);
}

/// Everything the details screen shows, as text, built once when the
/// transaction arrives: the same idea as [TransactionRow], for one screen.
@immutable
final class TransactionDetails {
  const TransactionDetails({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.spokenAmount,
    required this.isCredit,
    required this.isVoid,
    required this.status,
    required this.statusNote,
    required this.avatar,
    required this.palette,
    required this.initials,
    required this.steps,
    required this.lines,
    this.failure,
    this.failureNote,
  });

  /// [now] is local, for deciding when to show the year.
  factory TransactionDetails.from(
    Transaction transaction, {
    required DateTime now,
  }) {
    // The list row already knows the amount, avatar and colours.
    final row = TransactionRow.from(transaction, now: now);
    String at(DateTime time) => Formats.dateTime(time.toLocal(), now: now);
    final failed = transaction.status == TransactionStatus.failed;

    switch (transaction) {
      case final Transfer transfer:
        final recipient = transfer.recipient;
        final payout = _payoutLabel(recipient);
        return TransactionDetails(
          id: transfer.id,
          title: 'To ${recipient.displayName}',
          subtitle: transfer.note ?? payout,
          amount: row.amount,
          spokenAmount: '${Formats.spokenGbp(transfer.totalPence)} sent',
          isCredit: false,
          isVoid: row.isVoid,
          status: transfer.status,
          statusNote: switch (transfer.status) {
            TransactionStatus.processing => switch (transfer.expectedBy) {
              final DateTime by => 'Expected by ${at(by)}',
              null => 'On its way',
            },
            TransactionStatus.completed => _noteFor(
              transfer,
              EventType.paidOut,
              recipient.payoutMethod == PayoutMethod.cashPickup
                  ? 'Collected'
                  : 'Paid',
              at,
            ),
            TransactionStatus.failed => _noteFor(
              transfer,
              EventType.refunded,
              'Refunded',
              at,
            ),
          },
          avatar: row.avatar,
          palette: row.palette,
          initials: row.initials,
          steps: _steps(transfer, at),
          lines: List.unmodifiable([
            DetailLine(
              '${recipient.nickname ?? recipient.name} gets',
              Formats.usd(transfer.receiveCents),
            ),
            DetailLine('Sent to', payout),
            DetailLine(
              'Fee and rate',
              '${Formats.gbp(transfer.feePence)} · £1 = \$${transfer.rate}',
            ),
            const DetailLine('Paid from', 'GBP balance'),
            DetailLine('Reference', transfer.reference, selectable: true),
          ]),
          failure: transfer.failure?.message,
          failureNote: failed
              ? 'The ${Formats.gbp(transfer.totalPence)} is back in your '
                    'balance.'
              : null,
        );

      case final TopUp topUp:
        return TransactionDetails(
          id: topUp.id,
          title: 'Added money',
          subtitle: 'From ${topUp.card.label}',
          amount: row.amount,
          spokenAmount: '${Formats.spokenGbp(topUp.amountPence)} added',
          isCredit: row.isCredit,
          isVoid: row.isVoid,
          status: topUp.status,
          statusNote: '${failed ? 'Declined' : 'Added'} ${at(topUp.createdAt)}',
          avatar: row.avatar,
          palette: row.palette,
          initials: row.initials,
          // A top-up is instant: there's no journey to show.
          steps: const [],
          lines: List.unmodifiable([
            DetailLine('Added from', topUp.card.label),
            const DetailLine('Added to', 'GBP balance'),
            DetailLine('Reference', topUp.reference, selectable: true),
          ]),
          failure: topUp.failure?.message,
          failureNote: failed ? 'Nothing was added to your balance.' : null,
        );
    }
  }

  final String id;

  /// "To Riverside College", "Added money".
  final String title;

  /// The note, if there is one ("School fees for Tafadzwa Moyo, Form 4"),
  /// otherwise how it was paid ("Mobile wallet •• 0912").
  final String subtitle;

  /// "−£221.99".
  final String amount;

  /// "221 pounds 99 sent".
  final String spokenAmount;
  final bool isCredit;

  /// Failed: the amount is struck through.
  final bool isVoid;
  final TransactionStatus status;

  /// "Expected by 13 Dec, 12:00", "Paid 13 Dec, 09:14", "Refunded …".
  final String statusNote;
  final RowAvatar avatar;
  final RowPalette palette;
  final String initials;

  /// The timeline, oldest first. Empty for top-ups.
  final List<TimelineStep> steps;
  final List<DetailLine> lines;

  /// Why it failed, in the service's words.
  final String? failure;

  /// What happened to the money: "The £81.99 is back in your balance."
  final String? failureNote;

  /// The whole top of the screen as one sentence for screen readers.
  String get semanticsSummary =>
      '$title. $subtitle. $spokenAmount, ${status.label.toLowerCase()}, '
      '$statusNote';

  /// What "Copy details" puts on the clipboard, for pasting into a chat
  /// with support or with the recipient.
  String get copyText {
    final failure = this.failure;
    return [
      title,
      '$amount · ${status.label} · $statusNote',
      ?failure,
      for (final line in lines) '${line.label}: ${line.value}',
    ].join('\n');
  }

  static List<TimelineStep> _steps(
    Transfer transfer,
    String Function(DateTime) at,
  ) {
    final steps = [
      for (final event in transfer.events)
        TimelineStep(
          title: _stepTitle(event.type, transfer),
          time: at(event.at),
          state: event.type == EventType.failed
              ? TimelineStepState.failed
              : TimelineStepState.done,
        ),
    ];
    // Still processing: the last step hasn't happened yet, so it comes from
    // the payout method, with the expected time.
    if (transfer.status == TransactionStatus.processing) {
      steps.add(
        TimelineStep(
          title: _paidOutTitle(transfer.recipient),
          time: switch (transfer.expectedBy) {
            final DateTime by => 'Expected by ${at(by)}',
            null => 'Next',
          },
          state: TimelineStepState.current,
        ),
      );
    }
    return List.unmodifiable(steps);
  }

  static String _stepTitle(EventType type, Transfer transfer) {
    final recipient = transfer.recipient;
    return switch (type) {
      EventType.paymentReceived => 'Payment received',
      EventType.converted => 'Converted at £1 = \$${transfer.rate}',
      EventType.sentToPartner => switch (recipient.payoutMethod) {
        PayoutMethod.bank => 'Sent to ${recipient.institution ?? 'the bank'}',
        PayoutMethod.mobileWallet => 'Sent to the mobile wallet',
        PayoutMethod.cashPickup => 'Sent to the pickup agent',
      },
      EventType.readyToCollect =>
        'Ready to collect in ${recipient.city ?? 'Zimbabwe'}',
      EventType.paidOut => _paidOutTitle(recipient),
      EventType.failed => 'Transfer failed',
      EventType.refunded =>
        '${Formats.gbp(transfer.totalPence)} back in your balance',
    };
  }

  /// The last step of a transfer that worked: "Paid into Mum’s wallet".
  static String _paidOutTitle(Recipient recipient) {
    if (recipient.kind == RecipientKind.school) {
      return 'Paid into the school’s account';
    }
    final who = recipient.nickname ?? recipient.name.split(' ').first;
    return switch (recipient.payoutMethod) {
      PayoutMethod.bank => 'Paid into $who’s account',
      PayoutMethod.mobileWallet => 'Paid into $who’s wallet',
      PayoutMethod.cashPickup => 'Collected in ${recipient.city ?? 'Zimbabwe'}',
    };
  }

  /// "Mobile wallet •• 0912", "Highveld Bank •• 2231", "Cash pickup in
  /// Harare", "School fees · Highveld Bank •• 5508".
  static String _payoutLabel(Recipient recipient) {
    final last4 = recipient.accountLast4;
    final account = last4 == null ? '' : ' •• $last4';
    final bank = recipient.institution ?? 'Bank';
    if (recipient.kind == RecipientKind.school) {
      return 'School fees · $bank$account';
    }
    return switch (recipient.payoutMethod) {
      PayoutMethod.mobileWallet => 'Mobile wallet$account',
      PayoutMethod.bank => '$bank$account',
      PayoutMethod.cashPickup =>
        'Cash pickup in ${recipient.city ?? 'Zimbabwe'}',
    };
  }

  /// "Paid 13 Dec, 09:14", from the time of that event.
  static String _noteFor(
    Transfer transfer,
    EventType type,
    String verb,
    String Function(DateTime) at,
  ) {
    final event = transfer.events.where((e) => e.type == type).lastOrNull;
    return event == null ? verb : '$verb ${at(event.at)}';
  }

  @override
  bool operator ==(Object other) =>
      other is TransactionDetails &&
      other.id == id &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.amount == amount &&
      other.status == status &&
      other.statusNote == statusNote &&
      listEquals(other.steps, steps) &&
      listEquals(other.lines, lines) &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    amount,
    status,
    statusNote,
    Object.hashAll(steps),
    Object.hashAll(lines),
    failure,
  );
}
