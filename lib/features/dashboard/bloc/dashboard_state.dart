import 'package:flutter/foundation.dart';
import 'package:rw_core/rw_core.dart';

import '../../activity/activity.dart';

enum DashboardStatus {
  /// First load, or a retry after a failure: the skeleton shows.
  loading,

  /// Content on screen, possibly being refreshed underneath.
  loaded,

  /// Nothing to show: the full-page error with Try again.
  failed,
}

@immutable
final class DashboardState {
  const DashboardState({
    this.status = DashboardStatus.loading,
    this.wallet,
    this.recent = const [],
    this.refreshFailures = 0,
  });

  final DashboardStatus status;

  /// Null until the first successful load.
  final Wallet? wallet;

  /// The newest few transactions, already formatted.
  final List<TransactionRow> recent;

  /// Goes up by one each time a pull-to-refresh fails while content is on
  /// screen. The page shows a snack bar when it changes, so two failures in
  /// a row both show one, and the content stays.
  final int refreshFailures;

  DashboardState copyWith({DashboardStatus? status, int? refreshFailures}) {
    return DashboardState(
      status: status ?? this.status,
      wallet: wallet,
      recent: recent,
      refreshFailures: refreshFailures ?? this.refreshFailures,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DashboardState &&
      other.status == status &&
      other.wallet == wallet &&
      listEquals(other.recent, recent) &&
      other.refreshFailures == refreshFailures;

  @override
  int get hashCode =>
      Object.hash(status, wallet, Object.hashAll(recent), refreshFailures);

  @override
  String toString() =>
      'DashboardState($status, ${recent.length} recent, '
      'refreshFailures: $refreshFailures)';
}
