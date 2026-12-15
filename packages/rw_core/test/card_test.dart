import 'dart:io';

import 'package:rw_core/rw_core.dart';
import 'package:test/test.dart';

/// A SecretStore that's a plain map, as in pin_test.dart.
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
  // Tests run from packages/rw_core, so the app's assets are two levels up.
  MockWalletRepository wallets() => MockWalletRepository(
    () => File('../../assets/mock/wallet.json').readAsString(),
    latency: Duration.zero,
  );

  group('MockCardRepository', () {
    late _MemoryStore store;

    setUp(() => store = _MemoryStore());

    MockCardRepository cards() =>
        MockCardRepository(store, wallets: wallets(), latency: Duration.zero);

    test('builds the card from the wallet, not frozen, not in a wallet', () {
      expect(
        cards().watchCard().first,
        completion(
          const RwiziCard(last4: '6190', holderName: 'Tendai Moyo'),
        ),
      );
    });

    test('freezing reaches listeners and survives a restart', () async {
      final repository = cards();
      final seen = <RwiziCard>[];
      final listening = repository.watchCard().listen(seen.add);
      addTearDown(listening.cancel);
      await pumpEventQueue();

      await repository.setFrozen(true);
      await pumpEventQueue();

      expect(seen.map((card) => card.frozen), [false, true]);
      // A new repository on the same store: the app after a restart.
      expect((await cards().watchCard().first).frozen, isTrue);
    });

    test('markInWallet is kept too', () async {
      await cards().markInWallet();

      expect((await cards().watchCard().first).inWallet, isTrue);
    });

    test('a failed freeze changes nothing', () async {
      final repository = cards()..simulateOffline = true;

      await expectLater(
        repository.setFrozen(true),
        throwsA(isA<OfflineException>()),
      );
      expect(store.values, isEmpty);
      expect((await repository.watchCard().first).frozen, isFalse);
    });
  });

  group('MockWalletProvisioningService', () {
    const card = RwiziCard(last4: '6190', holderName: 'Tendai Moyo');

    test('says which wallet the phone has', () async {
      final apple = MockWalletProvisioningService(wallet: PhoneWallet.apple);
      final none = MockWalletProvisioningService(wallet: null);

      expect(await apple.availableWallet(), PhoneWallet.apple);
      expect(await none.availableWallet(), isNull);
    });

    test('adds the card', () async {
      final wallet = MockWalletProvisioningService(
        wallet: PhoneWallet.google,
        latency: Duration.zero,
      );

      expect(await wallet.addCard(card), isA<WalletAdded>());
    });

    test('failNextAdd fails once, then the next add works', () async {
      final wallet = MockWalletProvisioningService(
        wallet: PhoneWallet.apple,
        latency: Duration.zero,
      )..failNextAdd();

      expect(
        await wallet.addCard(card),
        isA<WalletAddFailed>().having((f) => f.code, 'code', 'WAL-502'),
      );
      expect(await wallet.addCard(card), isA<WalletAdded>());
    });

    test('offline fails every time', () async {
      final wallet = MockWalletProvisioningService(
        wallet: PhoneWallet.apple,
        latency: Duration.zero,
      )..simulateOffline = true;

      expect(await wallet.addCard(card), isA<WalletAddFailed>());
      expect(await wallet.addCard(card), isA<WalletAddFailed>());
    });

    test('adding with no wallet is a programming mistake', () {
      final none = MockWalletProvisioningService(wallet: null);

      // addCard is async, so the error arrives in the Future.
      expect(none.addCard(card), throwsStateError);
    });
  });
}
