import 'dart:convert';

import '../common/offline_exception.dart';
import 'profile.dart';

abstract interface class ProfileRepository {
  /// Who's signed in. Throws [OfflineException] when the service can't be
  /// reached.
  Future<Profile> getProfile();
}

/// Reads the seeded profile.json, passed in as [loadJson] for the same
/// reason as MockWalletRepository: rw_core can't open the app's assets.
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(
    this._loadJson, {
    this.latency = const Duration(milliseconds: 500),
  });

  final Future<String> Function() _loadJson;
  final Duration latency;

  /// The debug menu can switch this on to rehearse the error state.
  bool simulateOffline = false;

  @override
  Future<Profile> getProfile() async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
    final json = jsonDecode(await _loadJson()) as Map<String, Object?>;
    return ProfileDto.fromJson(json).toDomain();
  }
}
