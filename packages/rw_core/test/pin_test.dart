// If rw_core was created with `dart create`, import package:test/test.dart
// instead; the test functions are the same.
import 'package:flutter_test/flutter_test.dart';
import 'package:rw_core/rw_core.dart';

class _MemoryStore implements SecretStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  // Few iterations so the tests run fast. The maths is the same.
  const hasher = PinHasher(iterations: 1000);

  group('PinRules', () {
    test('rejects easy PINs', () {
      for (final pin in ['111111', '123456', '654321', '121212']) {
        expect(PinRules.isWeak(pin), isTrue, reason: pin);
      }
    });

    test('accepts an ordinary PIN', () {
      expect(PinRules.isWeak('482915'), isFalse);
    });

    test('checks the format', () {
      expect(PinRules.isValidFormat('482915'), isTrue);
      expect(PinRules.isValidFormat('48291'), isFalse);
      expect(PinRules.isValidFormat('48291a'), isFalse);
    });
  });

  group('PinHasher', () {
    test('the right PIN verifies and a wrong one does not', () async {
      final record = await hasher.hash('482915');
      expect(await hasher.verify('482915', record), isTrue);
      expect(await hasher.verify('482916', record), isFalse);
    });

    test('the same PIN gets a different salt and hash each time', () async {
      final a = await hasher.hash('482915');
      final b = await hasher.hash('482915');
      expect(a.salt, isNot(b.salt));
      expect(a.hash, isNot(b.hash));
    });

    test('a record survives being saved as JSON', () async {
      final record = await hasher.hash('482915');
      final restored = PinRecord.fromJson(record.toJson());
      expect(await hasher.verify('482915', restored), isTrue);
    });
  });

  group('SecurePinRepository', () {
    test('stores a hash, never the PIN', () async {
      final store = _MemoryStore();
      final pins = SecurePinRepository(store, hasher: hasher);

      await pins.savePin('482915');

      expect(await pins.hasPin(), isTrue);
      expect(await pins.checkPin('482915'), isTrue);
      expect(store.values.values.single, isNot(contains('482915')));
    });
  });
}
