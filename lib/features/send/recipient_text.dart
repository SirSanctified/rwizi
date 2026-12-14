import 'package:rw_core/rw_core.dart';

/// How the Send screens describe a recipient. Built from the recipient
/// alone, so every screen words it the same way.
extension RecipientText on Recipient {
  bool get _isSchool => kind == RecipientKind.school;

  String get _account => accountLast4 == null ? '' : ' •• $accountLast4';

  String get _bank => institution ?? 'Bank';

  /// "Tafadzwa", "Mum", "Riverside College": for "Send to …" and "… gets".
  String get shortName => _isSchool ? name : nickname ?? name.split(' ').first;

  /// Under the name in search results and recents: "Mobile wallet •• 0912",
  /// "School fees · Highveld Bank", "Bank · Highveld Bank •• 2231",
  /// "Cash pickup · Harare".
  String get howPaid {
    if (_isSchool) return 'School fees · $_bank';
    return switch (payoutMethod) {
      PayoutMethod.mobileWallet => 'Mobile wallet$_account',
      PayoutMethod.bank => 'Bank · $_bank$_account',
      PayoutMethod.cashPickup => 'Cash pickup · ${city ?? 'Zimbabwe'}',
    };
  }

  /// On the amount and review screens: "Highveld Bank •• 2231 · Bank
  /// deposit".
  String get accountLine {
    if (_isSchool) return '$_bank$_account · School fees';
    return switch (payoutMethod) {
      PayoutMethod.mobileWallet => 'Mobile wallet$_account',
      PayoutMethod.bank => '$_bank$_account · Bank deposit',
      PayoutMethod.cashPickup => 'Cash pickup in ${city ?? 'Zimbabwe'}',
    };
  }

  /// Under "… gets": "Arrives in about 1 hour".
  String get arrivalNote {
    if (_isSchool) return 'Arrives within a working day';
    return switch (payoutMethod) {
      PayoutMethod.mobileWallet => 'Arrives in a few minutes',
      PayoutMethod.bank => 'Arrives in about 1 hour',
      PayoutMethod.cashPickup => 'Ready to collect in about 15 minutes',
    };
  }

  /// The success page's message, given the dollars as text.
  String successMessage(String dollars) {
    if (_isSchool) {
      return '$name will get $dollars in its $_bank account, usually within '
          'a working day.';
    }
    return switch (payoutMethod) {
      PayoutMethod.mobileWallet =>
        '$shortName will get $dollars in their mobile wallet, usually within '
            'minutes.',
      PayoutMethod.bank =>
        '$shortName will get $dollars in their $_bank account, usually '
            'within an hour.',
      PayoutMethod.cashPickup =>
        '$shortName can collect $dollars in ${city ?? 'Zimbabwe'}, usually '
            'within 15 minutes. They\'ll need their ID and the reference.',
    };
  }
}
