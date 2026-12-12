import 'package:flutter/foundation.dart';

enum OtpStatus { entering, verifying, wrong, expired, locked, verified }

@immutable
class OtpState {
  const OtpState({
    this.code = '',
    this.status = OtpStatus.entering,
    this.triesLeft = 3,
  });

  final String code;
  final OtpStatus status;
  final int triesLeft;

  /// Only a fresh, complete code can be checked, so the same wrong code
  /// can't be sent twice and burn a try.
  bool get canVerify => code.length == 6 && status == OtpStatus.entering;

  bool get showsError =>
      status == OtpStatus.wrong || status == OtpStatus.expired;

  OtpState copyWith({String? code, OtpStatus? status, int? triesLeft}) {
    return OtpState(
      code: code ?? this.code,
      status: status ?? this.status,
      triesLeft: triesLeft ?? this.triesLeft,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OtpState &&
      other.code == code &&
      other.status == status &&
      other.triesLeft == triesLeft;

  @override
  int get hashCode => Object.hash(code, status, triesLeft);
}
