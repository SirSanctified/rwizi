import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:rw_core/rw_core.dart';

void main() {
  // Tests run from packages/rw_core, so the app's assets are two levels up.
  MockTransactionRepository repository({DateTime? now}) =>
      MockTransactionRepository(
        () => File('../../assets/mock/transactions.json').readAsString(),
        latency: Duration.zero,
        now: now == null ? null : () => now,
      );

  test('the seeded history adds up to the wallet balance', () async {
    final all = await repository().getTransactions();

    expect(all, hasLength(1000));
    final balance = all.fold(0, (sum, t) => sum + t.balanceChangePence);
    expect(balance, 124850); // £1,248.50, as in wallet.json
  });

  test('filters combine, and limit never overruns', () async {
    final transactions = repository();

    expect(await transactions.getTransactions(limit: 3), hasLength(3));
    expect(await transactions.getTransactions(limit: 5000), hasLength(1000));
    expect(
      await transactions.getTransactions(type: TransactionType.topUp),
      hasLength(96),
    );
    final mum = await transactions.getTransactions(search: 'mum', limit: 1);
    expect(mum.single, isA<Transfer>());
  });

  test('times move so the newest record is from today', () async {
    final now = DateTime.utc(2027, 3, 1, 12);
    final newest = (await repository(now: now).getTransactions(limit: 1))
        .single;

    // 17 min 56 s before generatedAt in the file, so that long before now.
    expect(
      now.difference(newest.createdAt),
      const Duration(minutes: 17, seconds: 56),
    );
  });

  test('offline throws, and an unknown id is not found', () async {
    final transactions = repository();
    await expectLater(
      transactions.getTransaction('txn_nope'),
      throwsA(isA<TransactionNotFound>()),
    );

    transactions.simulateOffline = true;
    await expectLater(
      transactions.getTransactions(),
      throwsA(isA<OfflineException>()),
    );
  });

  test('money formats like the designs', () {
    expect(Formats.gbp(124850), '£1,248.50');
    expect(Formats.gbp(-15199), '−£151.99');
    expect(Formats.gbp(50000, plus: true), '+£500.00');
    expect(Formats.usd(usdCentsFor(124850, '1.2684')), r'$1,583.60');
    expect(Formats.spokenGbp(15199), '151 pounds 99');
  });
}
