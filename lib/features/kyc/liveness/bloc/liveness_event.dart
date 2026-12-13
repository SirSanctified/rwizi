part of 'liveness_bloc.dart';

sealed class LivenessEvent {
  const LivenessEvent();
}

/// The person tapped Start.
final class LivenessStarted extends LivenessEvent {
  const LivenessStarted();
}

/// The person tapped Try again after a pass or a failure.
final class LivenessRetryRequested extends LivenessEvent {
  const LivenessRetryRequested();
}

/// From the debug menu, so a reviewer can see the failure path.
final class LivenessTimeoutForced extends LivenessEvent {
  const LivenessTimeoutForced();
}

// Internal events, added only by the bloc's own timers. Private, so no
// screen can fake a passed check.

final class _Ticked extends LivenessEvent {
  const _Ticked();
}

final class _CheckDetected extends LivenessEvent {
  const _CheckDetected();
}
