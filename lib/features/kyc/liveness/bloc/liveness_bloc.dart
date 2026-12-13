import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/transformers.dart';

part 'liveness_event.dart';
part 'liveness_state.dart';

/// Five shuffled checks, 15 seconds each. A Bloc, not a Cubit, because taps,
/// a per-second countdown and the check detector all feed the same state.
///
/// Until real face detection exists, a mock "detects" each check after
/// [mockDetectAfter]. The debug menu can force a timeout.
class LivenessBloc extends Bloc<LivenessEvent, LivenessState> {
  LivenessBloc({
    Random? random,
    this.secondsPerCheck = 15,
    this.mockDetectAfter = const Duration(seconds: 2),
  }) : _random = random ?? Random(),
       super(const LivenessState()) {
    // One handler, one event at a time: a tick and a passed check can never
    // interleave.
    on<LivenessEvent>(_onEvent, transformer: sequential());
  }

  /// Injected so tests get the same order every time.
  final Random _random;
  final int secondsPerCheck;
  final Duration mockDetectAfter;

  Timer? _ticker;
  Timer? _detector;

  void _onEvent(LivenessEvent event, Emitter<LivenessState> emit) {
    switch (event) {
      case LivenessStarted():
        _onStarted(emit);
      case _Ticked():
        _onTicked(emit);
      case _CheckDetected():
        _onCheckDetected(emit);
      case LivenessTimeoutForced():
        _onTimeoutForced();
      case LivenessRetryRequested():
        _onRetryRequested(emit);
    }
  }

  void _onStarted(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.idle) return;
    final checks = List<LivenessCheck>.of(LivenessCheck.values)
      ..shuffle(_random);
    emit(
      LivenessState(
        phase: LivenessPhase.running,
        checks: List.unmodifiable(checks),
        secondsLeft: secondsPerCheck,
      ),
    );
    _startCheckTimers();
  }

  void _onTicked(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.running) return; // a late tick
    final left = state.secondsLeft - 1;
    if (left <= 0) {
      _fail(emit);
    } else {
      emit(state.copyWith(secondsLeft: left));
    }
  }

  void _onCheckDetected(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.running) return;
    final next = state.current + 1;
    if (next >= state.checks.length) {
      _stopTimers();
      emit(state.copyWith(phase: LivenessPhase.passed, current: next));
      return;
    }
    emit(state.copyWith(current: next, secondsLeft: secondsPerCheck));
    _startCheckTimers();
  }

  /// Cancels the detector so the check can never pass, letting the
  /// existing _ticker count down to 0 and trigger _fail() naturally.
  void _onTimeoutForced() {
    if (state.phase != LivenessPhase.running) return;
    _detector?.cancel();
    _detector = null;
  }

  void _fail(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.running) return;
    _stopTimers();
    emit(state.copyWith(phase: LivenessPhase.failed));
  }

  void _onRetryRequested(Emitter<LivenessState> emit) {
    if (state.phase == LivenessPhase.running) return;
    _stopTimers();
    emit(const LivenessState());
  }

  /// Timers never emit: they add events, and the handler does the emitting.
  void _startCheckTimers() {
    _stopTimers(); // never two at once
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const _Ticked()),
    );
    // TODO: replace with results from real face detection.
    _detector = Timer(mockDetectAfter, () => add(const _CheckDetected()));
  }

  void _stopTimers() {
    _ticker?.cancel();
    _detector?.cancel();
    _ticker = null;
    _detector = null;
  }

  @override
  Future<void> close() {
    _stopTimers(); // otherwise add() after close would throw every second
    return super.close();
  }
}
