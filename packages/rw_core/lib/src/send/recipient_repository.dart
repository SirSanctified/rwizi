import 'dart:convert';

import '../activity/transaction.dart';
import '../activity/transaction_dto.dart';
import '../common/offline_exception.dart';

/// The people and schools Tendai sends to.
abstract interface class RecipientRepository {
  /// Everyone, most recently paid first.
  Future<List<Recipient>> recent();

  /// Recipients with a word in their name or nickname that starts with
  /// [query]: "ta" finds Tafadzwa, Tatenda and Takunda, not "Riverside
  /// CollEge" or "Nyasha Chikore". Case doesn't matter.
  Future<List<Recipient>> search(String query);
}

/// Reads the seeded recipients.json, passed in as [loadJson] for the same
/// reason as the other mocks: rw_core can't open the app's assets.
///
/// The last one, "Test Reject", is a test value from the brief: sending to
/// them is always declined, to show that error page.
class MockRecipientRepository implements RecipientRepository {
  MockRecipientRepository(
    this._loadJson, {
    this.latency = const Duration(milliseconds: 400),
  });

  final Future<String> Function() _loadJson;
  final Duration latency;

  /// The debug menu switches this on to rehearse the error states.
  bool simulateOffline = false;

  Future<List<Recipient>>? _cache;

  @override
  Future<List<Recipient>> recent() async {
    await _network();
    return _all();
  }

  @override
  Future<List<Recipient>> search(String query) async {
    final words = query.trim().toLowerCase();
    if (words.isEmpty) return const [];
    await _network();
    return List.unmodifiable(
      (await _all()).where((recipient) => nameMatchStart(recipient, words) >= 0),
    );
  }

  Future<void> _network() async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
  }

  /// Parsed once and kept; a failed load isn't kept, so the next call tries
  /// again.
  Future<List<Recipient>> _all() {
    return _cache ??= _load().catchError((Object error, StackTrace stack) {
      _cache = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<List<Recipient>> _load() async {
    final json = jsonDecode(await _loadJson()) as Map<String, Object?>;
    if (json case {'recipients': final List<Object?> items}) {
      return List.unmodifiable([
        for (final item in items)
          if (item is Map<String, Object?>)
            RecipientDto.fromJson(item).toDomain()
          else
            throw const FormatException('Expected a list of recipients'),
      ]);
    }
    throw const FormatException('recipients.json: unexpected shape');
  }
}

/// Where [query] starts in the recipient's display name, at the start of a
/// word, or -1. Case doesn't matter. The mock searches with it, and the
/// Send screen uses it to bold the letters that matched.
int nameMatchStart(Recipient recipient, String query) {
  final name = recipient.displayName.toLowerCase();
  final wanted = query.trim().toLowerCase();
  if (wanted.isEmpty) return -1;
  var index = name.indexOf(wanted);
  while (index >= 0) {
    final previous = index == 0 ? ' ' : name[index - 1];
    // A letter before it means the middle of a word: "CollEge" for "e".
    final atWordStart = previous.toLowerCase() == previous.toUpperCase();
    if (atWordStart) return index;
    index = name.indexOf(wanted, index + 1);
  }
  return -1;
}

extension RecipientDtoMapping on RecipientDto {
  Recipient toDomain() => Recipient(
    id: id,
    name: name,
    kind: kind,
    payoutMethod: payoutMethod,
    nickname: nickname,
    institution: institution,
    accountLast4: accountLast4,
    city: city,
  );
}
