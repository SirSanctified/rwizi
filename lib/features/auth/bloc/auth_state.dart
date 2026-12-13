part of 'auth_bloc.dart';

enum AuthStatus {
  /// Still reading secure storage at launch.
  unknown,

  /// No account on this phone.
  signedOut,

  /// A PIN exists.
  signedIn,
}

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.isLocked = false,
    this.isChecking = false,
    this.unlockFailed = false,
  });

  final AuthStatus status;

  /// The lock cover is showing. Only ever true while signed in.
  final bool isLocked;

  /// A PIN is being checked (hashing takes about a second).
  final bool isChecking;

  /// The last unlock attempt used the wrong PIN.
  final bool unlockFailed;

  AuthState copyWith({
    AuthStatus? status,
    bool? isLocked,
    bool? isChecking,
    bool? unlockFailed,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLocked: isLocked ?? this.isLocked,
      isChecking: isChecking ?? this.isChecking,
      unlockFailed: unlockFailed ?? this.unlockFailed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AuthState &&
      other.status == status &&
      other.isLocked == isLocked &&
      other.isChecking == isChecking &&
      other.unlockFailed == unlockFailed;

  @override
  int get hashCode => Object.hash(status, isLocked, isChecking, unlockFailed);

  @override
  String toString() =>
      'AuthState($status, locked: $isLocked, checking: $isChecking, '
      'failed: $unlockFailed)';
}
