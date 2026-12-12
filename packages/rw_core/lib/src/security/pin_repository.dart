import '../validators/pin_rules.dart';
import 'pin_hasher.dart';
import 'secret_store.dart';

/// Everything the app may do with a PIN. Screens and cubits depend on this
/// interface; tests pass a fake.
abstract interface class PinRepository {
  Future<bool> hasPin();

  /// Hashes [pin] and stores the record. Throws if storage fails.
  Future<void> savePin(String pin);

  Future<bool> checkPin(String pin);
}

/// The real repository: hashes with [PinHasher] and keeps the record in a
/// [SecretStore]. Lockout after wrong PINs comes with the unlock screen.
class SecurePinRepository implements PinRepository {
  SecurePinRepository(this._store, {this._hasher = const PinHasher()});

  final SecretStore _store;
  final PinHasher _hasher;

  static const String _recordKey = 'security.pin_record';

  @override
  Future<bool> hasPin() async => (await _store.read(_recordKey)) != null;

  @override
  Future<void> savePin(String pin) async {
    if (!PinRules.isValidFormat(pin)) {
      throw ArgumentError('A PIN is exactly ${PinRules.length} digits.');
    }
    final record = await _hasher.hash(pin);
    await _store.write(_recordKey, record.toJson());
  }

  @override
  Future<bool> checkPin(String pin) async {
    final raw = await _store.read(_recordKey);
    if (raw == null) return false;
    return _hasher.verify(pin, PinRecord.fromJson(raw));
  }
}
