import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import '../../../core/bloc/transformers.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Who is using the app: nobody yet, signed out, or signed in (and whether
/// the app is locked). AppGate and the lock cover draw from this state.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._pins,
    DateTime Function()? now,
    Duration Function()? lockAfter,
  }) : _now = now ?? DateTime.now,
       _lockAfter = lockAfter ?? _oneMinute,
       super(const AuthState()) {
    // One handler for every event, one at a time: an unlock attempt, a lock
    // and a sign-out can never interleave.
    on<AuthEvent>(_onEvent, transformer: sequential());
  }

  final PinRepository _pins;

  /// Injected so tests can move time forward without waiting.
  final DateTime Function() _now;

  /// How long the app may sit in the background before it locks. A
  /// function, read each time the app comes back, so a change in Profile
  /// applies straight away (app.dart passes the saved setting).
  final Duration Function() _lockAfter;

  static Duration _oneMinute() => const Duration(minutes: 1);

  StreamSubscription<bool>? _pinSubscription;
  DateTime? _hiddenAt;
  int _wrongPinAttempts = 0;
  DateTime? _pinRetryNotBefore;

  Future<void> _onEvent(AuthEvent event, Emitter<AuthState> emit) {
    return switch (event) {
      AuthStarted() => _onStarted(emit),
      _PinChanged(:final hasPin) => _onPinChanged(hasPin, emit),
      AppHidden() => _onHidden(),
      AppShown() => _onShown(emit),
      UnlockRequested(:final pin) => _onUnlockRequested(pin, emit),
      SignOutRequested() => _onSignOutRequested(),
      BiometricUnlocked() => _onBiometricUnlocked(emit),
    };
  }

  Future<void> _onStarted(Emitter<AuthState> emit) async {
    // A PIN on this phone means an account exists, so open locked.
    final hasPin = await _pins.hasPin();
    _wrongPinAttempts = 0;
    _pinRetryNotBefore = null;
    emit(
      hasPin
          ? const AuthState(status: AuthStatus.signedIn, isLocked: true)
          : const AuthState(status: AuthStatus.signedOut),
    );

    // Later changes (a PIN created during onboarding, or deleted on
    // sign-out) arrive as events. Following the stream with emit.forEach
    // would keep this handler running for ever, and with the sequential
    // transformer every later event would wait behind it.
    await _pinSubscription?.cancel();
    _pinSubscription = _pins
        .hasPinChanges()
        .skip(1) // the first value is the answer just handled
        .listen((hasPin) => add(_PinChanged(hasPin)));
  }

  Future<void> _onPinChanged(bool hasPin, Emitter<AuthState> emit) async {
    // Just created: signed in and unlocked. Deleted: signed out.
    _wrongPinAttempts = 0;
    _pinRetryNotBefore = null;
    emit(
      hasPin
          ? state.copyWith(status: AuthStatus.signedIn)
          : const AuthState(status: AuthStatus.signedOut),
    );
  }

  Future<void> _onHidden() async {
    if (state.status == AuthStatus.signedIn && !state.isLocked) {
      _hiddenAt = _now();
    }
  }

  Future<void> _onShown(Emitter<AuthState> emit) async {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null || state.status != AuthStatus.signedIn) return;
    if (_now().difference(hiddenAt) >= _lockAfter()) {
      emit(state.copyWith(isLocked: true, unlockFailed: false));
    }
  }

  Future<void> _onUnlockRequested(String pin, Emitter<AuthState> emit) async {
    if (!state.isLocked) return;

    final retryNotBefore = _pinRetryNotBefore;
    if (retryNotBefore != null) {
      if (_now().isBefore(retryNotBefore)) {
        emit(state.copyWith(isChecking: false, unlockFailed: true));
        return;
      }
      _pinRetryNotBefore = null;
    }

    emit(state.copyWith(isChecking: true, unlockFailed: false));
    final correct = await _pins.checkPin(pin);

    if (correct) {
      _wrongPinAttempts = 0;
      _pinRetryNotBefore = null;
      emit(
        state.copyWith(isChecking: false, isLocked: false, unlockFailed: false),
      );
      return;
    }

    _wrongPinAttempts++;

    if (_wrongPinAttempts >= 10) {
      _wrongPinAttempts = 0;
      _pinRetryNotBefore = null;
      emit(state.copyWith(isChecking: false, unlockFailed: true));
      // The PIN stream reports false and signs the app out, requiring OTP
      // before a new PIN can be created.
      await _pins.deletePin();
      return;
    }

    if (_wrongPinAttempts >= 5) {
      // 5 attempts: 30 s, 6 attempts: 60 s, 7 attempts: 2 min, etc.
      final waitSeconds = 30 * (1 << (_wrongPinAttempts - 5));
      _pinRetryNotBefore = _now().add(Duration(seconds: waitSeconds));
    }

    emit(state.copyWith(isChecking: false, isLocked: true, unlockFailed: true));
  }

  Future<void> _onSignOutRequested() async {
    _wrongPinAttempts = 0;
    _pinRetryNotBefore = null;
    // The PIN stream then reports false, which signs the app out. One
    // source of truth, so there's no second emit to keep in step.
    await _pins.deletePin();
  }

  Future<void> _onBiometricUnlocked(Emitter<AuthState> emit) async {
    // A PIN check already running wins; its answer arrives next.
    if (!state.isLocked || state.isChecking) return;
    emit(state.copyWith(isLocked: false, unlockFailed: false));
  }

  @override
  Future<void> close() async {
    await _pinSubscription?.cancel();
    return super.close();
  }
}
