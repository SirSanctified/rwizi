import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import 'create_pin_state.dart';

/// Create a PIN, type it again, save it.
///
/// create ─6 digits─▶ confirm ─same 6─▶ saving ─▶ saved
///   ▲  weak PIN: stay  │ different: back to create
///   └──────────────────┘
class CreatePinCubit extends Cubit<CreatePinState> {
  CreatePinCubit(this._pins) : super(const CreatePinState());

  final PinRepository _pins;

  /// The digits typed so far, and the first PIN while it is confirmed.
  /// Private fields, never part of the emitted state.
  String _entry = '';
  String? _first;

  Future<void> digitPressed(int digit) async {
    if (!state.acceptsInput || _entry.length == PinRules.length) return;
    _entry += '$digit';
    emit(CreatePinState(phase: state.phase, length: _entry.length));
    if (_entry.length == PinRules.length) await _onComplete();
  }

  void deletePressed() {
    if (!state.acceptsInput || _entry.isEmpty) return;
    _entry = _entry.substring(0, _entry.length - 1);
    emit(CreatePinState(phase: state.phase, length: _entry.length));
  }

  /// From the confirm step: forget the first PIN and choose again.
  void startOver() {
    if (!state.acceptsInput) return;
    _forget();
    emit(const CreatePinState());
  }

  Future<void> _onComplete() async {
    if (state.phase == PinPhase.create) {
      if (PinRules.isWeak(_entry)) {
        _forget();
        emit(const CreatePinState(error: PinError.weak));
        return;
      }
      _first = _entry;
      _entry = '';
      emit(const CreatePinState(phase: PinPhase.confirm));
      return;
    }

    if (_entry != _first) {
      _forget();
      emit(const CreatePinState(error: PinError.mismatch));
      return;
    }

    emit(const CreatePinState(phase: PinPhase.saving, length: PinRules.length));
    try {
      await _pins.savePin(_entry);
      if (!isClosed) {
        emit(
          const CreatePinState(phase: PinPhase.saved, length: PinRules.length),
        );
      }
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(const CreatePinState(error: PinError.saveFailed));
    } finally {
      _forget(); // the PIN is only needed until it is hashed
    }
  }

  void _forget() {
    _entry = '';
    _first = null;
  }

  @override
  Future<void> close() {
    _forget();
    return super.close();
  }
}
