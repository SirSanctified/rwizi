/// How long Rwizi may sit in the background before it locks. A setting in
/// Profile; AuthBloc reads the duration each time the app comes back.
enum AutoLockDelay {
  immediately(Duration.zero, 'Immediately'),
  oneMinute(Duration(minutes: 1), 'After 1 minute'),
  fiveMinutes(Duration(minutes: 5), 'After 5 minutes'),
  fifteenMinutes(Duration(minutes: 15), 'After 15 minutes');

  const AutoLockDelay(this.duration, this.label);

  final Duration duration;

  /// As Profile shows it: "After 1 minute".
  final String label;

  /// What a new install starts with, and what an unknown saved value
  /// falls back to.
  static const AutoLockDelay standard = AutoLockDelay.oneMinute;
}
