import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rwizi/features/activity/transaction_details.dart';

void main() {
  // The file's generatedAt, so the mock moves no times.
  final generatedAt = DateTime.utc(2026, 12, 13, 9, 30);
  final now = generatedAt.toLocal();

  // The newest four records are the ones from the designs: Mum (completed),
  // Riverside College (processing), +£500 (top-up), Tafadzwa (failed).
  late List<Transaction> newest;

  setUpAll(() async {
    final repository = MockTransactionRepository(
      () => File('assets/mock/transactions.json').readAsString(),
      latency: Duration.zero,
      now: () => generatedAt,
    );
    newest = await repository.getTransactions(limit: 4);
  });

  test('a completed wallet transfer ends with the payout', () {
    final details = TransactionDetails.from(newest[0], now: now);

    expect(details.title, 'To Mum (Rudo Moyo)');
    expect(details.steps.last.title, 'Paid into Mum’s wallet');
    expect(
      details.steps.map((s) => s.state),
      everyElement(TimelineStepState.done),
    );
    expect(details.statusNote, startsWith('Paid '));
    expect(details.lines.first, const DetailLine('Mum gets', r'$190.26'));
  });

  test('a processing transfer shows the step still to come', () {
    final details = TransactionDetails.from(newest[1], now: now);

    expect(details.title, 'To Riverside College');
    expect(details.subtitle, 'School fees for Tafadzwa Moyo, Form 4');
    expect(details.steps.map((s) => s.state), [
      TimelineStepState.done,
      TimelineStepState.done,
      TimelineStepState.done,
      TimelineStepState.current,
    ]);
    expect(details.steps[2].title, 'Sent to Highveld Bank');
    expect(details.steps.last.title, 'Paid into the school’s account');
    expect(details.steps.last.time, startsWith('Expected by'));
    expect(
      details.lines.first,
      const DetailLine('Riverside College gets', r'$279.05'),
    );
  });

  test('a top-up has no timeline, and copying includes the reference', () {
    final details = TransactionDetails.from(newest[2], now: now);

    expect(details.title, 'Added money');
    expect(details.amount, '+£500.00');
    expect(details.steps, isEmpty);
    expect(details.copyText, contains(newest[2].reference));
  });

  test('a failed transfer says why, and that the money came back', () {
    final details = TransactionDetails.from(newest[3], now: now);

    expect(details.isVoid, isTrue);
    expect(details.failure, isNotNull);
    expect(details.failureNote, 'The £81.99 is back in your balance.');
    expect(
      details.steps.map((s) => s.state),
      contains(TimelineStepState.failed),
    );
    expect(details.steps.last.title, '£81.99 back in your balance');
    expect(details.statusNote, startsWith('Refunded '));
  });
}
