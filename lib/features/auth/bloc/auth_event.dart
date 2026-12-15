part of 'auth_bloc.dart';

/// Everything that can happen to the session. Sealed, so AuthBloc's switch
/// must handle every event or it won't compile.
sealed class AuthEvent {
  const AuthEvent();
}

/// The app has launched. Added once, when AuthBloc is created.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// The app went out of view (home button, app switcher, screen off).
final class AppHidden extends AuthEvent {
  const AppHidden();
}

/// The app came back into view.
final class AppShown extends AuthEvent {
  const AppShown();
}

final class UnlockRequested extends AuthEvent {
  const UnlockRequested(this.pin);

  final String pin;

  /// BlocObserver logs events, so the PIN is never part of the text.
  @override
  String toString() => 'UnlockRequested(pin: ••••••)';
}

final class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}

/// The system Face ID or fingerprint prompt passed (see UnlockPage). It
/// only unlocks the app: sending money still asks for the PIN.
final class BiometricUnlocked extends AuthEvent {
  const BiometricUnlocked();
}

/// Internal: the PIN repository reported a change. Private, so no screen
/// can pretend a PIN exists.
final class _PinChanged extends AuthEvent {
  const _PinChanged(this.hasPin);

  final bool hasPin;
}
