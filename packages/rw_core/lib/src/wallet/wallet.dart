import '../format/formats.dart';

/// The GBP wallet as the JSON has it.
class WalletDto {
  const WalletDto({
    required this.holderFirstName,
    required this.holderLastName,
    required this.currency,
    required this.balancePence,
    required this.rate,
    required this.feePence,
    required this.cardLast4,
  });

  factory WalletDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'holderFirstName': final String holderFirstName,
      'holderLastName': final String holderLastName,
      'currency': final String currency,
      'balancePence': final int balancePence,
      'rate': final String rate,
      'feePence': final int feePence,
      'cardLast4': final String cardLast4,
    }) {
      return WalletDto(
        holderFirstName: holderFirstName,
        holderLastName: holderLastName,
        currency: currency,
        balancePence: balancePence,
        rate: rate,
        feePence: feePence,
        cardLast4: cardLast4,
      );
    }
    throw const FormatException('WalletDto: unexpected shape');
  }

  final String holderFirstName;
  final String holderLastName;
  final String currency;
  final int balancePence;
  final String rate;
  final int feePence;
  final String cardLast4;
}

/// Tendai's GBP wallet: the balance, today's rate and fee, and the Rwizi
/// debit card that spends from it.
final class Wallet {
  const Wallet({
    required this.holderFirstName,
    required this.holderLastName,
    required this.balancePence,
    required this.rate,
    required this.feePence,
    required this.cardLast4,
  });

  final String holderFirstName;
  final String holderLastName;
  final int balancePence;

  /// Today's GBP to USD rate, like "1.2684".
  final String rate;

  /// The flat fee per transfer, in pence.
  final int feePence;
  final String cardLast4;

  /// The balance at today's rate, in US cents: £1,248.50 is $1,583.60.
  int get balanceUsdCents => usdCentsFor(balancePence, rate);

  /// "TM".
  String get initials => [holderFirstName, holderLastName]
      .where((name) => name.isNotEmpty)
      .map((name) => name[0].toUpperCase())
      .join();

  @override
  bool operator ==(Object other) =>
      other is Wallet &&
      other.holderFirstName == holderFirstName &&
      other.holderLastName == holderLastName &&
      other.balancePence == balancePence &&
      other.rate == rate &&
      other.feePence == feePence &&
      other.cardLast4 == cardLast4;

  @override
  int get hashCode => Object.hash(
    holderFirstName,
    holderLastName,
    balancePence,
    rate,
    feePence,
    cardLast4,
  );
}

extension WalletDtoMapping on WalletDto {
  Wallet toDomain() {
    if (currency != 'GBP') {
      throw FormatException('Expected a GBP wallet, got $currency');
    }
    return Wallet(
      holderFirstName: holderFirstName,
      holderLastName: holderLastName,
      balancePence: balancePence,
      rate: rate,
      feePence: feePence,
      cardLast4: cardLast4,
    );
  }
}
