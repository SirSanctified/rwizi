import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import 'otp_state.dart';

class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._auth, {this.lockDuration = const Duration(minutes: 10)})
    : super(const OtpState());

  final AuthRepository _auth;
  final Duration lockDuration;
  Timer? _unlockTimer;

  void codeChanged(String code) {
    // Locked or checking: ignore typing.
    if (state.status == OtpStatus.locked ||
        state.status == OtpStatus.verifying) {
      return;
    }
    // Any new typing clears the error.
    emit(state.copyWith(code: code, status: OtpStatus.entering));
  }

  Future<void> verify() async {
    if (!state.canVerify) return; // also stops double taps
    emit(state.copyWith(status: OtpStatus.verifying));

    final result = await _auth.verifyOtp(state.code);
    if (isClosed) return; // the person left while we waited

    switch (result) {
      case OtpResult.verified:
        emit(state.copyWith(status: OtpStatus.verified));
      case OtpResult.expired:
        emit(state.copyWith(status: OtpStatus.expired));
      case OtpResult.wrong:
        final triesLeft = state.triesLeft - 1;
        if (triesLeft > 0) {
          emit(state.copyWith(status: OtpStatus.wrong, triesLeft: triesLeft));
        } else {
          emit(state.copyWith(status: OtpStatus.locked, triesLeft: 0));
          _unlockTimer?.cancel();
          _unlockTimer = Timer(lockDuration, () => emit(const OtpState()));
        }
    }
  }

  @override
  Future<void> close() {
    _unlockTimer?.cancel(); // no emit after the screen is gone
    return super.close();
  }
}
