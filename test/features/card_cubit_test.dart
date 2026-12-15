import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rwizi/features/card/bloc/card_cubit.dart';

class _MemoryStore implements SecretStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  late _MemoryStore store;
  late MockCardRepository cards;
  late MockWalletProvisioningService wallets;

  setUp(() {
    store = _MemoryStore();
    cards = MockCardRepository(
      store,
      // flutter test runs from the app's root, where assets/ lives.
      wallets: MockWalletRepository(
        () => File('assets/mock/wallet.json').readAsString(),
        latency: Duration.zero,
      ),
      latency: Duration.zero,
    );
    wallets = MockWalletProvisioningService(
      wallet: PhoneWallet.apple,
      latency: Duration.zero,
    );
  });

  Future<CardCubit> started() async {
    final cubit = CardCubit(cards: cards, wallets: wallets);
    addTearDown(cubit.close);
    await cubit.start();
    await pumpEventQueue();
    return cubit;
  }

  test('loads the card and the wallet', () async {
    final cubit = await started();

    expect(cubit.state.load, CardLoad.ready);
    expect(cubit.state.card?.last4, '6190');
    expect(cubit.state.wallet, PhoneWallet.apple);
    expect(cubit.state.walletStatus, WalletStatus.notAdded);
    expect(cubit.state.canAdd, isTrue);
  });

  test('adding goes adding → added, and is kept', () async {
    final cubit = await started();
    final statuses = <WalletStatus>[];
    final listening = cubit.stream.listen((s) => statuses.add(s.walletStatus));
    addTearDown(listening.cancel);

    final result = await cubit.addToWallet();
    await pumpEventQueue();

    expect(result, isA<WalletAdded>());
    expect(statuses.first, WalletStatus.adding);
    expect(statuses.last, WalletStatus.added);
    // Never back to "not added" on the way.
    expect(statuses.skip(1), everyElement(WalletStatus.added));
    expect(store.values['card.in_wallet'], 'true');
  });

  test('a failed add keeps its code until the next try', () async {
    final cubit = await started();
    wallets.failNextAdd();

    final failed = await cubit.addToWallet();
    expect(failed, isA<WalletAddFailed>());
    expect(cubit.state.walletStatus, WalletStatus.failed);
    expect(cubit.state.failureCode, 'WAL-502');
    expect(cubit.state.canAdd, isTrue);

    expect(await cubit.addToWallet(), isA<WalletAdded>());
    expect(cubit.state.failureCode, isNull);
  });

  test('no wallet: unavailable, and adding does nothing', () async {
    wallets.wallet = null;
    final cubit = await started();

    expect(cubit.state.walletStatus, WalletStatus.unavailable);
    expect(await cubit.addToWallet(), isNull);
  });

  test('checkWallet picks up a wallet set up later', () async {
    wallets.wallet = null;
    final cubit = await started();

    wallets.wallet = PhoneWallet.google;
    await cubit.checkWallet();

    expect(cubit.state.wallet, PhoneWallet.google);
    expect(cubit.state.walletStatus, WalletStatus.notAdded);
  });

  test('a frozen card can’t be added', () async {
    final cubit = await started();
    expect(await cubit.setFrozen(true), isTrue);

    expect(cubit.state.card?.frozen, isTrue);
    expect(cubit.state.canAdd, isFalse);
    expect(await cubit.addToWallet(), isNull);
  });

  test('a failed freeze puts the switch back', () async {
    final cubit = await started();
    cards.simulateOffline = true;

    expect(await cubit.setFrozen(true), isFalse);
    expect(cubit.state.card?.frozen, isFalse);
    expect(cubit.state.freezing, isFalse);
  });
}
