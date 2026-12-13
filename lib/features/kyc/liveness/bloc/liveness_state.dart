part of 'liveness_bloc.dart';

/// The five prompts. The screen turns each into an instruction and an icon.
enum LivenessCheck { lookStraight, turnLeft, turnRight, blink, smile }

enum LivenessPhase { idle, running, passed, failed }

@immutable
class LivenessState {
  const LivenessState({
    this.phase = LivenessPhase.idle,
    this.checks = const <LivenessCheck>[],
    this.current = 0,
    this.secondsLeft = 0,
  });

  final LivenessPhase phase;

  /// The checks in this attempt's shuffled order. Unmodifiable: every change
  /// makes a new list, so equality can see it.
  final List<LivenessCheck> checks;

  /// Index of the check in progress, and how many have passed.
  final int current;

  final int secondsLeft;

  LivenessCheck? get currentCheck =>
      phase == LivenessPhase.running && current < checks.length
      ? checks[current]
      : null;

  LivenessCheck? get failedCheck =>
      phase == LivenessPhase.failed && current < checks.length
      ? checks[current]
      : null;

  LivenessState copyWith({
    LivenessPhase? phase,
    List<LivenessCheck>? checks,
    int? current,
    int? secondsLeft,
  }) {
    return LivenessState(
      phase: phase ?? this.phase,
      checks: checks ?? this.checks,
      current: current ?? this.current,
      secondsLeft: secondsLeft ?? this.secondsLeft,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LivenessState &&
      other.phase == phase &&
      listEquals(other.checks, checks) &&
      other.current == current &&
      other.secondsLeft == secondsLeft;

  @override
  int get hashCode =>
      Object.hash(phase, Object.hashAll(checks), current, secondsLeft);

  @override
  String toString() =>
      'LivenessState($phase, check ${current + 1}/${checks.length}, '
      '${secondsLeft}s)';
}
