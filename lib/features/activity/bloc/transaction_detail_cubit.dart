import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import '../transaction_details.dart';

enum TransactionDetailStatus { loading, loaded, notFound, failed }

@immutable
final class TransactionDetailState {
  const TransactionDetailState({
    this.status = TransactionDetailStatus.loading,
    this.details,
  });

  final TransactionDetailStatus status;

  /// Set when loaded.
  final TransactionDetails? details;

  @override
  bool operator ==(Object other) =>
      other is TransactionDetailState &&
      other.status == status &&
      other.details == details;

  @override
  int get hashCode => Object.hash(status, details);
}

/// One transaction's details, loaded by id.
///
/// By id, not handed over by the list: Home's rows, the Activity list and
/// (later) a notification can all open it with nothing but the id, and it
/// always shows the latest status.
class TransactionDetailCubit extends Cubit<TransactionDetailState> {
  TransactionDetailCubit({
    required this._transactions,
    required this.id,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const TransactionDetailState());

  final String id;
  final TransactionRepository _transactions;
  final DateTime Function() _now;

  Future<void> load() async {
    if (state.status != TransactionDetailStatus.loading) {
      emit(const TransactionDetailState());
    }
    try {
      final transaction = await _transactions.getTransaction(id);
      if (isClosed) return;
      emit(
        TransactionDetailState(
          status: TransactionDetailStatus.loaded,
          details: TransactionDetails.from(transaction, now: _now()),
        ),
      );
    } on TransactionNotFound {
      if (!isClosed) {
        emit(
          const TransactionDetailState(
            status: TransactionDetailStatus.notFound,
          ),
        );
      }
    } on Exception catch (error, stackTrace) {
      // Not found is checked first: it's an Exception too, but a different
      // answer, not a failure.
      addError(error, stackTrace);
      if (!isClosed) {
        emit(
          const TransactionDetailState(status: TransactionDetailStatus.failed),
        );
      }
    }
  }
}
