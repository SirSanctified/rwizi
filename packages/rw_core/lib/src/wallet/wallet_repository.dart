import 'dart:convert';

import '../common/offline_exception.dart';
import 'wallet.dart';

abstract interface class WalletRepository {
  /// The latest balance and rate. Throws [OfflineException] when the
  /// service can't be reached.
  Future<Wallet> getWallet();
}

/// Reads the seeded wallet.json, passed in as [loadJson] for the same reason
/// as MockTransactionRepository: rw_core can't open the app's assets.
class MockWalletRepository implements WalletRepository {
  MockWalletRepository(
    this._loadJson, {
    this.latency = const Duration(milliseconds: 800),
  });

  final Future<String> Function() _loadJson;
  final Duration latency;

  /// The debug menu switches this on to rehearse the error states.
  bool simulateOffline = false;

  @override
  Future<Wallet> getWallet() async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
    final json = jsonDecode(await _loadJson()) as Map<String, Object?>;
    return WalletDto.fromJson(json).toDomain();
  }
}
