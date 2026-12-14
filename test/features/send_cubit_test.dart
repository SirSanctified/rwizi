import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rwizi/features/send/bloc/send_cubit.dart';

/// Accepts one PIN. Only checkPin matters to the cubit.
class _FakePins implements PinRepository {
  @override
  Future<bool> checkPin(String pin) async => pin == '246810';

  @override
  Future<bool> hasPin() async => true;

  @override
  Stream<bool> hasPinChanges() => Stream.value(true);

  @override
  Future<void> savePin(String pin) async {}

  @override
  Future<void> deletePin() async {}
}

/// Remembers every reference it's asked to send.
class _RecordingTransfers implements TransferRepository {
  _RecordingTransfers(this._inner);

  final TransferRepository _inner;
  final List<String> references = [];

  /// Set to make every send throw, like a dropped connection.
  Exception? failWith;

  @override
  Future<Quote> quote() => _inner.quote();

  @override
  Future<TransferResult> send(TransferRequest request) async {
    references.add(request.reference);
    if (failWith case final error?) throw error;
    return _inner.send(request);
  }
}

void main() {
  // flutter test runs from the app's root, where assets/ lives.
  Future<String> asset(String name) => File('assets/mock/$name').readAsString();

  late MockWalletRepository wallets;
  late _RecordingTransfers transfers;
  late Recipient mum;

  setUp(() async {
    wallets = MockWalletRepository(
      () => asset('wallet.json'),
      latency: Duration.zero,
    );
    transfers = _RecordingTransfers(
      MockTransferRepository(
        wallets: wallets,
        transactions: MockTransactionRepository(
          () => asset('transactions.json'),
          latency: Duration.zero,
        ),
        latency: Duration.zero,
      ),
    );
    mum = (await MockRecipientRepository(
      () => asset('recipients.json'),
      latency: Duration.zero,
    ).recent()).first;
  });

  SendCubit cubit() => SendCubit(
    recipient: mum,
    wallets: wallets,
    transfers: transfers,
    pins: _FakePins(),
    random: Random(1),
  );

  test('loads the balance and a quote together', () async {
    final send = cubit();
    addTearDown(send.close);

    await send.load();

    expect(send.state.load, SendLoad.ready);
    expect(send.state.wallet!.balancePence, 124850);
    expect(send.state.quote!.feePence, 199);
    expect(send.quoteLocked, isTrue);
  });

  test('checks the amount as it is typed', () async {
    final send = cubit();
    addTearDown(send.close);
    await send.load();

    send.amountChanged('4');
    expect(send.state.check, isA<AmountTooSmall>());
    expect(send.state.canReview, isFalse);

    send.amountChanged('150');
    expect(send.state.sendPence, 15000);
    expect(send.state.canReview, isTrue);

    send.amountChanged('1300');
    expect(send.state.check, isA<AmountOverBalance>());
  });

  test('a wrong PIN sends nothing', () async {
    final send = cubit();
    addTearDown(send.close);
    await send.load();
    send.amountChanged('20');

    expect(await send.approve('000000'), isNull);
    expect(transfers.references, isEmpty);
    expect(send.state.sending, isFalse);
  });

  test('a retry keeps the reference; a new amount gets a new one', () async {
    final send = cubit();
    addTearDown(send.close);
    await send.load();

    // £13.00 always times out.
    send.amountChanged('13');
    expect(await send.approve('246810'), isA<TransferTimedOut>());
    expect(await send.approve('246810'), isA<TransferTimedOut>());
    expect(transfers.references, hasLength(2));
    expect(transfers.references[0], transfers.references[1]);

    send.amountChanged('20');
    expect(await send.approve('246810'), isA<TransferSent>());
    expect(transfers.references[2], isNot(transfers.references[0]));
  });

  test('an exception reads as "didn’t go through"', () async {
    final send = cubit();
    addTearDown(send.close);
    await send.load();
    send.amountChanged('20');

    transfers.failWith = const OfflineException();

    expect(await send.approve('246810'), isA<TransferTimedOut>());
    expect(send.reference, isNotNull); // kept for Try again
    expect(send.state.sending, isFalse);
  });
}
