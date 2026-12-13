import 'dart:async';

import '../security/secret_store.dart';
import 'kyc_models.dart';

/// The identity check, as the app sees it. The single source of truth for
/// the identity status: flows write to it, app-wide state listens to it.
abstract interface class KycRepository {
  /// The current status first, then every change.
  Stream<IdentityStatus> statusChanges();

  Future<SubmitResult> submit(KycSubmission submission);
}

/// A stand-in for the real service. It keeps the status in the SecretStore
/// so "In review" survives a restart.
class MockKycRepository implements KycRepository {
  MockKycRepository(
    this._store, {
    this.delay = const Duration(milliseconds: 900),
  });

  final SecretStore _store;

  /// So the "submitting" state is visible.
  final Duration delay;

  /// The debug menu can switch this on to rehearse the offline path.
  bool simulateOffline = false;

  static const String _statusKey = 'kyc.status';

  final StreamController<IdentityStatus> _changes =
      StreamController<IdentityStatus>.broadcast();
  IdentityStatus? _status;

  Future<IdentityStatus> _current() async {
    final cached = _status;
    if (cached != null) return cached;
    final saved = await _store.read(_statusKey);
    return _status =
        IdentityStatus.values.asNameMap()[saved] ?? IdentityStatus.notStarted;
  }

  @override
  Stream<IdentityStatus> statusChanges() async* {
    // A broadcast stream only delivers future events, so a late subscriber
    // (Home, opened after a submit) gets the current value first.
    yield await _current();
    yield* _changes.stream;
  }

  @override
  Future<SubmitResult> submit(KycSubmission submission) async {
    await Future<void>.delayed(delay);
    if (simulateOffline) return SubmitResult.offline;
    if (!submission.livenessPassed) return SubmitResult.rejected;
    await _setStatus(IdentityStatus.inReview);
    return SubmitResult.submitted;
  }

  /// For the debug menu: pretend the review finished.
  Future<void> debugSetStatus(IdentityStatus status) => _setStatus(status);

  Future<void> _setStatus(IdentityStatus status) async {
    _status = status;
    await _store.write(_statusKey, status.name);
    _changes.add(status);
  }
}
