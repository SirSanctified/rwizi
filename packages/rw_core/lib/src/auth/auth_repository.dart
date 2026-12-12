enum OtpResult { verified, wrong, expired }

abstract interface class AuthRepository {
  Future<OtpResult> verifyOtp(String code);
}

/// The take-home's test codes. Swap in a real API client later;
/// nothing else changes, because the cubit only knows the interface.
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay; // so the loading state is visible

  @override
  Future<OtpResult> verifyOtp(String code) async {
    await Future<void>.delayed(delay);
    return switch (code) {
      '123456' => OtpResult.verified,
      '000000' => OtpResult.expired,
      _ => OtpResult.wrong,
    };
  }
}
