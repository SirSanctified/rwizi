import 'package:flutter/foundation.dart';

enum PinPhase { create, confirm, saving, saved }

enum PinError { weak, mismatch, saveFailed }

/// What the Create PIN screen shows.
///
/// It holds how many digits are typed, never the digits. States are logged
/// by BlocObserver and visible in DevTools, so the PIN stays inside the
/// cubit instead.
@immutable
class CreatePinState {
  const CreatePinState({
    this.phase = PinPhase.create,
    this.length = 0,
    this.error,
  });

  final PinPhase phase;
  final int length;
  final PinError? error;

  bool get acceptsInput =>
      phase == PinPhase.create || phase == PinPhase.confirm;

  // No copyWith: every change builds a whole new state, which also clears
  // the error unless a new one is given. Simpler than a copyWith that has
  // to tell "leave the error" from "remove the error".

  @override
  bool operator ==(Object other) =>
      other is CreatePinState &&
      other.phase == phase &&
      other.length == length &&
      other.error == error;

  @override
  int get hashCode => Object.hash(phase, length, error);
}
