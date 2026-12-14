import 'dart:io';
import 'dart:math';

import 'package:rw_core/rw_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parsePence', () {
    test('reads pounds and pence', () {
      expect(parsePence('200'), 20000);
      expect(parsePence('200.5'), 20050);
      expect(parsePence('200.05'), 20005);
      expect(parsePence('.5'), 50);
      expect(parsePence('13.'), 1300);
      expect(parsePence(' 13.00 '), 1300);
    });

    test('is null for nothing, or for anything that is not an amount', () {
      for (final text in ['', ' ', '.', '1.234', '12,50', '-5', 'abc']) {
        expect(parsePence(text), isNull, reason: '"$text"');
      }
      // Eight digits: more than the box allows.
      expect(parsePence('12345678'), isNull);
    });
  });

  group('checkAmount', () {
    // The seeded wallet: £1,248.50, with a £1.99 fee.
    AmountCheck check(int? pence) =>
        checkAmount(sendPence: pence, feePence: 199, balancePence: 124850);

    test('needs an amount, and at least £5', () {
      expect(check(null), isA<AmountEmpty>());
      expect(check(0), isA<AmountEmpty>());
      expect(check(499), isA<AmountTooSmall>());
      expect(check(500), isA<AmountOk>());
    });

    test('counts the fee against the balance', () {
      // £1,246.51 + £1.99 is exactly the balance.
      expect(check(124651), isA<AmountOk>());
      expect(
        check(124652),
        isA<AmountOverBalance>().having(
          (over) => over.maxSendPence,
          'maxSendPence',
          124651,
        ),
      );
    });

    test('stops at the single-transfer limit', () {
      expect(
        checkAmount(sendPence: 300001, feePence: 199, balancePence: 1000000),
        isA<AmountTooLarge>(),
      );
    });
  });

  test('a quote prices like the seeded history', () {
    final quote = Quote(
      rate: '1.2684',
      feePence: 199,
      lockedUntil: DateTime.utc(2027),
    );
    // Mum's newest transfer: £150 sent, £151.99 paid, $190.26 received.
    expect(quote.receiveCentsFor(15000), 19026);
    expect(quote.totalFor(15000), 15199);
    expect(quote.isLockedAt(DateTime.utc(2026, 12, 31)), isTrue);
    expect(quote.isLockedAt(DateTime.utc(2027)), isFalse);
  });

  test('references are short and hard to misread', () {
    final random = Random(7);
    for (var i = 0; i < 50; i++) {
      expect(
        TransferRequest.newReference(random),
        matches(RegExp(r'^RWZ-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}$')),
      );
    }
  });

  group('MockRecipientRepository', () {
    // Tests run from packages/rw_core, so the app's assets are two levels up.
    final recipients = MockRecipientRepository(
      () => File('../../assets/mock/recipients.json').readAsString(),
      latency: Duration.zero,
    );

    test('lists everyone, most recent first', () async {
      final recent = await recipients.recent();
      expect(recent, hasLength(7));
      expect(recent.first.displayName, 'Mum (Rudo Moyo)');
      expect(recent.last.name, 'Test Reject');
    });

    test('matches the start of any word, in any case', () async {
      final ta = await recipients.search('ta');
      expect(ta.map((r) => r.name), [
        'Tafadzwa Moyo',
        'Tatenda Ncube',
        'Takunda Chari',
      ]);

      // "Moyo" is a whole word in two names; "oyo" starts none.
      expect(await recipients.search('MOYO'), hasLength(2));
      expect(await recipients.search('oyo'), isEmpty);
      expect(await recipients.search('  '), isEmpty);
    });

    test('nameMatchStart finds where to bold', () async {
      final mum = (await recipients.recent()).first;
      expect(nameMatchStart(mum, 'mum'), 0);
      expect(nameMatchStart(mum, 'rudo'), 5); // after "Mum ("
      expect(nameMatchStart(mum, 'udo'), -1);
    });
  });

  group('MockTransferRepository', () {
    final now = DateTime.utc(2026, 12, 14, 9);
    late MockWalletRepository wallets;
    late MockTransactionRepository transactions;
    late MockTransferRepository transfers;
    late List<Recipient> people;

    setUp(() async {
      wallets = MockWalletRepository(
        () => File('../../assets/mock/wallet.json').readAsString(),
        latency: Duration.zero,
      );
      transactions = MockTransactionRepository(
        () => File('../../assets/mock/transactions.json').readAsString(),
        latency: Duration.zero,
        now: () => now,
      );
      transfers = MockTransferRepository(
        wallets: wallets,
        transactions: transactions,
        latency: Duration.zero,
        now: () => now,
      );
      people = await MockRecipientRepository(
        () => File('../../assets/mock/recipients.json').readAsString(),
        latency: Duration.zero,
      ).recent();
    });

    Recipient named(String name) => people.firstWhere((r) => r.name == name);

    Future<TransferRequest> request(
      String name,
      int sendPence, {
      String reference = 'RWZ-TEST-0001',
    }) async => TransferRequest(
      reference: reference,
      recipient: named(name),
      sendPence: sendPence,
      quote: await transfers.quote(),
    );

    test(
      'a transfer comes back processing, and updates balance and list',
      () async {
        var changes = 0;
        final listening = transactions.changes.listen((_) => changes++);
        addTearDown(listening.cancel);

        final result = await transfers.send(await request('Rudo Moyo', 15000));

        final transfer = (result as TransferSent).transfer;
        expect(transfer.status, TransactionStatus.processing);
        expect(transfer.totalPence, 15199);
        expect(transfer.receiveCents, 19026);
        expect(transfer.expectedBy, now.add(const Duration(minutes: 10)));

        expect((await wallets.getWallet()).balancePence, 124850 - 15199);
        final newest = (await transactions.getTransactions(limit: 1)).single;
        expect(newest.id, transfer.id);
        await Future<void>.delayed(Duration.zero); // let the stream deliver
        expect(changes, 1);
      },
    );

    test('the same reference twice is one transfer', () async {
      final first = await transfers.send(await request('Rudo Moyo', 15000));
      final again = await transfers.send(await request('Rudo Moyo', 15000));

      expect(identical(first, again), isTrue);
      expect((await wallets.getWallet()).balancePence, 124850 - 15199);
      expect(await transactions.getTransactions(limit: 5000), hasLength(1001));
    });

    test('£13.00 times out, and nothing moves', () async {
      final result = await transfers.send(await request('Rudo Moyo', 1300));

      expect(result, isA<TransferTimedOut>());
      expect((await wallets.getWallet()).balancePence, 124850);
      expect(await transactions.getTransactions(limit: 5000), hasLength(1000));
    });

    test('"Test Reject" is declined', () async {
      final result = await transfers.send(await request('Test Reject', 2000));

      expect(
        result,
        isA<TransferDeclined>().having(
          (declined) => declined.reason,
          'reason',
          DeclineReason.accountRejected,
        ),
      );
    });

    test('more than the balance is declined', () async {
      final result = await transfers.send(await request('Rudo Moyo', 124700));

      expect(
        result,
        isA<TransferDeclined>().having(
          (declined) => declined.reason,
          'reason',
          DeclineReason.insufficientFunds,
        ),
      );
    });

    test('an ended quote is declined', () async {
      final stale = TransferRequest(
        reference: 'RWZ-TEST-0002',
        recipient: named('Rudo Moyo'),
        sendPence: 2000,
        quote: Quote(
          rate: '1.2684',
          feePence: 199,
          lockedUntil: now.subtract(const Duration(seconds: 1)),
        ),
      );

      final result = await transfers.send(stale);

      expect(
        result,
        isA<TransferDeclined>().having(
          (declined) => declined.reason,
          'reason',
          DeclineReason.quoteExpired,
        ),
      );
    });

    test('failNextSend fails once, then a retry goes through', () async {
      transfers.failNextSend(MockSendFailure.timeout);

      final first = await transfers.send(await request('Rudo Moyo', 2000));
      final retry = await transfers.send(await request('Rudo Moyo', 2000));

      expect(first, isA<TransferTimedOut>());
      expect(retry, isA<TransferSent>());
    });
  });
}
