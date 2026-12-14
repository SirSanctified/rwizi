import 'dart:math';

import '../activity/transaction.dart';
import '../format/formats.dart';

/// Today's rate and fee, held for [lockedUntil] so the price can't move
/// between the amount screen and the PIN.
final class Quote {
  const Quote({
    required this.rate,
    required this.feePence,
    required this.lockedUntil,
  });

  /// GBP to USD, like "1.2684".
  final String rate;
  final int feePence;
  final DateTime lockedUntil;

  /// What the recipient gets for [sendPence], in US cents.
  int receiveCentsFor(int sendPence) => usdCentsFor(sendPence, rate);

  /// What leaves the balance: the amount plus the fee.
  int totalFor(int sendPence) => sendPence + feePence;

  bool isLockedAt(DateTime now) => now.isBefore(lockedUntil);

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.rate == rate &&
      other.feePence == feePence &&
      other.lockedUntil == lockedUntil;

  @override
  int get hashCode => Object.hash(rate, feePence, lockedUntil);
}

/// One transfer, ready to send.
final class TransferRequest {
  const TransferRequest({
    required this.reference,
    required this.recipient,
    required this.sendPence,
    required this.quote,
  });

  /// Made by the app before the first attempt, and sent again unchanged on
  /// every retry of the same transfer. The server treats a reference it has
  /// already accepted as a repeat, not a new transfer: if the answer to the
  /// first attempt got lost, Try again can't send the money twice. (This is
  /// an idempotency key.)
  final String reference;
  final Recipient recipient;
  final int sendPence;
  final Quote quote;

  int get totalPence => quote.totalFor(sendPence);
  int get receiveCents => quote.receiveCentsFor(sendPence);

  /// "RWZ-8F3K-29QD", from letters and digits that can't be misread
  /// (no O and 0, no I and 1).
  static String newReference([Random? random]) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final source = random ?? Random.secure();
    String part() => String.fromCharCodes([
      for (var i = 0; i < 4; i++)
        alphabet.codeUnitAt(source.nextInt(alphabet.length)),
    ]);
    return 'RWZ-${part()}-${part()}';
  }
}

/// What the server said. Expected outcomes are values the screen must
/// handle, not exceptions it might forget to catch.
sealed class TransferResult {
  const TransferResult();
}

final class TransferSent extends TransferResult {
  const TransferSent(this.transfer);

  final Transfer transfer;
}

/// No answer in time. Nothing was taken, and trying again with the same
/// request is safe.
final class TransferTimedOut extends TransferResult {
  const TransferTimedOut();

  /// For the "Error NET-504" line, which support can search for.
  String get code => 'NET-504';
}

enum DeclineReason {
  insufficientFunds('BAL-402'),
  accountRejected('ACC-403'),

  /// The rate lock ran out before the transfer arrived.
  quoteExpired('RATE-409');

  const DeclineReason(this.code);

  final String code;
}

/// The server answered no. Nothing was taken.
final class TransferDeclined extends TransferResult {
  const TransferDeclined(this.reason);

  final DeclineReason reason;
}

/// The smallest and largest single transfer.
abstract final class SendLimits {
  static const int minPence = 500; // £5.00
  static const int maxPence = 300000; // £3,000.00
}

/// What's wrong with an amount, if anything. The screen shows one message
/// per case, so they're separate classes rather than one string.
sealed class AmountCheck {
  const AmountCheck();

  bool get isOk => this is AmountOk;
}

final class AmountEmpty extends AmountCheck {
  const AmountEmpty();
}

final class AmountTooSmall extends AmountCheck {
  const AmountTooSmall();
}

final class AmountTooLarge extends AmountCheck {
  const AmountTooLarge();
}

/// The amount plus the fee is more than the balance.
final class AmountOverBalance extends AmountCheck {
  const AmountOverBalance(this.maxSendPence);

  /// The most that can be sent once the fee is paid.
  final int maxSendPence;
}

final class AmountOk extends AmountCheck {
  const AmountOk();
}

AmountCheck checkAmount({
  required int? sendPence,
  required int feePence,
  required int balancePence,
}) {
  if (sendPence == null || sendPence == 0) return const AmountEmpty();
  if (sendPence < SendLimits.minPence) return const AmountTooSmall();
  if (sendPence > SendLimits.maxPence) return const AmountTooLarge();
  if (sendPence + feePence > balancePence) {
    return AmountOverBalance(max(0, balancePence - feePence));
  }
  return const AmountOk();
}

/// What someone typed, in pence: "200" is 20000, "200.5" is 20050, "200.05"
/// is 20005. Null for anything that isn't an amount, or for nothing at all.
int? parsePence(String text) {
  final match = RegExp(r'^(\d{0,7})(?:\.(\d{0,2}))?$').firstMatch(text.trim());
  if (match == null) return null;
  final whole = match.group(1) ?? '';
  final fraction = match.group(2) ?? '';
  if (whole.isEmpty && fraction.isEmpty) return null;
  final pounds = whole.isEmpty ? 0 : int.parse(whole);
  final pence = fraction.isEmpty ? 0 : int.parse(fraction.padRight(2, '0'));
  return pounds * 100 + pence;
}
