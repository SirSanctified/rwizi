import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import '../../activity/activity.dart';
import 'dashboard_state.dart';

export 'dashboard_state.dart';

/// Home's data: the wallet and the newest transactions, loaded together.
///
/// The identity tile isn't here: IdentityCubit already holds that status
/// for the whole app, and Home reads it directly.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required this._wallets,
    required this._transactions,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const DashboardState()) {
    // A new transfer changes the balance and the recent rows.
    _changes = _transactions.changes.listen((_) => refresh());
  }

  /// How many rows Home shows under "Recent activity".
  static const int recentCount = 10;

  final WalletRepository _wallets;
  final TransactionRepository _transactions;
  final DateTime Function() _now;

  late final StreamSubscription<void> _changes;

  Future<void>? _inFlight;

  /// The first load, and Try again after a failure: shows the skeleton.
  Future<void> load() => _run(refreshing: false);

  /// Pull to refresh. Keeps what's on screen while it loads; if it fails,
  /// the content stays and [DashboardState.refreshFailures] goes up.
  /// Returns when finished, which is what RefreshIndicator waits for.
  Future<void> refresh() => _run(refreshing: true);

  /// One fetch at a time: a second pull or a double tap on Try again joins
  /// the one already running instead of starting a race.
  Future<void> _run({required bool refreshing}) {
    return _inFlight ??= _fetch(refreshing: refreshing).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _fetch({required bool refreshing}) async {
    final keepContent = refreshing && state.status == DashboardStatus.loaded;
    if (!keepContent) emit(state.copyWith(status: DashboardStatus.loading));

    try {
      // Both requests start now and run side by side; .wait is Dart's
      // Promise.all, with the types of both results kept.
      final (wallet, recent) = await (
        _wallets.getWallet(),
        _transactions.getTransactions(limit: recentCount),
      ).wait;
      if (isClosed) return;

      final now = _now();
      emit(
        DashboardState(
          status: DashboardStatus.loaded,
          wallet: wallet,
          recent: List.unmodifiable([
            for (final transaction in recent)
              TransactionRow.from(transaction, now: now),
          ]),
          refreshFailures: state.refreshFailures,
        ),
      );
    } on ParallelWaitError catch (error, stackTrace) {
      // .wait wraps the failures in one ParallelWaitError (an Error, not an
      // Exception), whichever request failed.
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        keepContent
            ? state.copyWith(refreshFailures: state.refreshFailures + 1)
            : state.copyWith(status: DashboardStatus.failed),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
