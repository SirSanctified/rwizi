import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

enum RecipientsStatus { loading, loaded, failed }

@immutable
final class RecipientsState {
  const RecipientsState({
    this.status = RecipientsStatus.loading,
    this.recent = const [],
  });

  final RecipientsStatus status;

  /// Everyone, most recently paid first.
  final List<Recipient> recent;

  @override
  bool operator ==(Object other) =>
      other is RecipientsState &&
      other.status == status &&
      listEquals(other.recent, recent);

  @override
  int get hashCode => Object.hash(status, Object.hashAll(recent));
}

/// The Send tab's "Recent" list. The search box doesn't go through here:
/// Autocomplete asks the repository directly (see _RecipientSearch).
class RecipientsCubit extends Cubit<RecipientsState> {
  RecipientsCubit(this._recipients) : super(const RecipientsState());

  final RecipientRepository _recipients;

  Future<void> load() async {
    if (state.status != RecipientsStatus.loading) {
      emit(const RecipientsState());
    }
    try {
      final recent = await _recipients.recent();
      if (!isClosed) {
        emit(
          RecipientsState(status: RecipientsStatus.loaded, recent: recent),
        );
      }
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) {
        emit(const RecipientsState(status: RecipientsStatus.failed));
      }
    }
  }
}
